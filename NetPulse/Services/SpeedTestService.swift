import Foundation

/// Fetches public IP / ISP / City from lightweight public HTTPS endpoints.
final class PublicIPService {
    private struct IPWhoResponse: Decodable {
        let success: Bool?
        let ip: String?
        let city: String?
        let country: String?
        let connection: ConnectionInfo?

        struct ConnectionInfo: Decodable {
            let isp: String?
            let org: String?
        }
    }

    private struct IPApiResponse: Decodable {
        let ip: String?
        let city: String?
        let country_name: String?
        let org: String?
    }

    func fetchPublicInfo() async -> PublicIPInfo? {
        if let info = await fetchFromIPWho() {
            return info
        }
        return await fetchFromIPApi()
    }

    private func fetchFromIPWho() async -> PublicIPInfo? {
        guard let url = URL(string: "https://ipwho.is/") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 6.0
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let decoded = try JSONDecoder().decode(IPWhoResponse.self, from: data)
            guard decoded.success != false, let ip = decoded.ip else { return nil }
            return PublicIPInfo(
                ip: ip,
                city: decoded.city,
                country: decoded.country,
                isp: decoded.connection?.isp ?? decoded.connection?.org
            )
        } catch {
            return nil
        }
    }

    private func fetchFromIPApi() async -> PublicIPInfo? {
        guard let url = URL(string: "https://ipapi.co/json/") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 6.0
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let decoded = try JSONDecoder().decode(IPApiResponse.self, from: data)
            guard let ip = decoded.ip else { return nil }
            return PublicIPInfo(
                ip: ip,
                city: decoded.city,
                country: decoded.country_name,
                isp: decoded.org
            )
        } catch {
            return nil
        }
    }
}

/// Performs real HTTPS streaming Download and Upload throughput measurements in Mbps.
final class SpeedTestService: NSObject, URLSessionDataDelegate, URLSessionTaskDelegate {
    private var session: URLSession?
    private var currentTask: URLSessionTask?
    private var startNs: UInt64 = 0
    private var lastReportNs: UInt64 = 0
    private var totalBytesTransferred: Int64 = 0
    private var maxDurationSeconds: Double = 7.0
    private var isCancelled = false

    private var onProgress: ((Double) -> Void)?
    private var continuation: CheckedContinuation<Double, Error>?
    private let lock = NSLock()

    func cancel() {
        lock.lock()
        isCancelled = true
        let task = currentTask
        let sess = session
        currentTask = nil
        session = nil
        let cont = continuation
        continuation = nil
        lock.unlock()

        task?.cancel()
        sess?.invalidateAndCancel()
        cont?.resume(throwing: CancellationError())
    }

    func measureDownloadMbps(onProgress: @escaping (Double) -> Void) async throws -> Double {
        let bytesToRequest = 25_000_000
        guard let url = URL(string: "https://speed.cloudflare.com/__down?bytes=\(bytesToRequest)") else {
            throw URLError(.badURL)
        }
        return try await runTransfer(
            request: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 15),
            isUpload: false,
            uploadData: nil,
            onProgress: onProgress
        )
    }

    func measureUploadMbps(onProgress: @escaping (Double) -> Void) async throws -> Double {
        guard let url = URL(string: "https://speed.cloudflare.com/__up") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")

        // 8 MB payload for real HTTPS upload throughput test
        let payloadSize = 8_000_000
        let payload = Data(repeating: 0x5A, count: payloadSize)
        return try await runTransfer(
            request: request,
            isUpload: true,
            uploadData: payload,
            onProgress: onProgress
        )
    }

    private func runTransfer(
        request: URLRequest,
        isUpload: Bool,
        uploadData: Data?,
        onProgress: @escaping (Double) -> Void
    ) async throws -> Double {
        return try await withCheckedThrowingContinuation { cont in
            let config = URLSessionConfiguration.ephemeral
            config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            config.urlCache = nil

            let newSession = URLSession(configuration: config, delegate: self, delegateQueue: nil)

            lock.lock()
            self.isCancelled = false
            self.session = newSession
            self.onProgress = onProgress
            self.totalBytesTransferred = 0
            self.startNs = DispatchTime.now().uptimeNanoseconds
            self.lastReportNs = self.startNs
            self.continuation = cont

            let task: URLSessionTask
            if isUpload, let uploadData {
                task = newSession.uploadTask(with: request, from: uploadData)
            } else {
                task = newSession.dataTask(with: request)
            }
            self.currentTask = task
            lock.unlock()

            task.resume()
        }
    }

    private func computeMbps(bytes: Int64, elapsedNs: UInt64) -> Double {
        let seconds = max(0.05, Double(elapsedNs) / 1_000_000_000.0)
        return (Double(bytes) * 8.0) / (seconds * 1_000_000.0)
    }

    private func finishSuccess(mbps: Double) {
        lock.lock()
        let cont = continuation
        let sess = session
        continuation = nil
        currentTask = nil
        session = nil
        lock.unlock()

        sess?.finishTasksAndInvalidate()
        cont?.resume(returning: mbps)
    }

    private func finishFailure(_ error: Error) {
        lock.lock()
        let cont = continuation
        let sess = session
        continuation = nil
        currentTask = nil
        session = nil
        lock.unlock()

        sess?.invalidateAndCancel()
        cont?.resume(throwing: error)
    }

    // MARK: - URLSessionDataDelegate / URLSessionTaskDelegate
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        lock.lock()
        guard !isCancelled else {
            lock.unlock()
            return
        }
        totalBytesTransferred += Int64(data.count)
        let now = DispatchTime.now().uptimeNanoseconds
        let elapsedNs = now - startNs
        let elapsedSec = Double(elapsedNs) / 1_000_000_000.0
        let mbps = computeMbps(bytes: totalBytesTransferred, elapsedNs: elapsedNs)
        let shouldReport = (now - lastReportNs) > 150_000_000
        if shouldReport { lastReportNs = now }
        let progressCb = onProgress
        lock.unlock()

        if shouldReport {
            progressCb?(mbps)
        }

        if elapsedSec >= maxDurationSeconds {
            dataTask.cancel()
            finishSuccess(mbps: mbps)
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didSendBodyData bytesSent: Int64,
        totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        lock.lock()
        guard !isCancelled else {
            lock.unlock()
            return
        }
        totalBytesTransferred = totalBytesSent
        let now = DispatchTime.now().uptimeNanoseconds
        let elapsedNs = now - startNs
        let elapsedSec = Double(elapsedNs) / 1_000_000_000.0
        let mbps = computeMbps(bytes: totalBytesSent, elapsedNs: elapsedNs)
        let shouldReport = (now - lastReportNs) > 150_000_000
        if shouldReport { lastReportNs = now }
        let progressCb = onProgress
        lock.unlock()

        if shouldReport {
            progressCb?(mbps)
        }

        if elapsedSec >= maxDurationSeconds {
            task.cancel()
            finishSuccess(mbps: mbps)
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        lock.lock()
        let alreadyHandled = (continuation == nil)
        let bytes = totalBytesTransferred
        let elapsedNs = DispatchTime.now().uptimeNanoseconds - startNs
        let cancelled = isCancelled
        lock.unlock()

        if alreadyHandled { return }

        if let error {
            let nsErr = error as NSError
            if nsErr.domain == NSURLErrorDomain && nsErr.code == NSURLErrorCancelled && !cancelled && bytes > 0 {
                finishSuccess(mbps: computeMbps(bytes: bytes, elapsedNs: elapsedNs))
            } else {
                finishFailure(error)
            }
        } else {
            finishSuccess(mbps: computeMbps(bytes: bytes, elapsedNs: elapsedNs))
        }
    }
}
