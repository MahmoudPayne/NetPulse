import Foundation
import Network

/// Thread-safe one-shot guard ensuring a CheckedContinuation resumes at most once.
private final class PingContinuationGuard {
    private let lock = NSLock()
    private var isCompleted = false
    private let continuation: CheckedContinuation<Double?, Never>

    init(_ continuation: CheckedContinuation<Double?, Never>) {
        self.continuation = continuation
    }

    func finish(with value: Double?) {
        lock.lock()
        guard !isCompleted else {
            lock.unlock()
            return
        }
        isCompleted = true
        lock.unlock()
        continuation.resume(returning: value)
    }
}

/// Performs real network latency measurements via TCP handshake (NWConnection) or HTTP HEAD (URLSession).
final class PingService {
    private let queue = DispatchQueue(label: "com.netpulse.ping", qos: .userInitiated)
    private let timeoutSeconds: TimeInterval = 3.0

    func measure(server: ServerNode, method: PingProtocol) async -> Double? {
        switch method {
        case .tcp:
            return await measureTCP(host: server.host, port: server.port)
        case .http:
            return await measureHTTP(urlString: server.httpsURL)
        }
    }

    /// Measures real TCP handshake round-trip time (SYN -> SYN-ACK) without ICMP privileges.
    private func measureTCP(host: String, port: UInt16) async -> Double? {
        guard let nwPort = NWEndpoint.Port(rawValue: port) else { return nil }

        return await withCheckedContinuation { continuation in
            let guardBox = PingContinuationGuard(continuation)
            let connection = NWConnection(
                host: NWEndpoint.Host(host),
                port: nwPort,
                using: .tcp
            )

            let startNs = DispatchTime.now().uptimeNanoseconds

            let timeoutWork = DispatchWorkItem {
                connection.cancel()
                guardBox.finish(with: nil)
            }
            queue.asyncAfter(deadline: .now() + timeoutSeconds, execute: timeoutWork)

            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    let elapsedNs = DispatchTime.now().uptimeNanoseconds - startNs
                    let ms = Double(elapsedNs) / 1_000_000.0
                    timeoutWork.cancel()
                    connection.cancel()
                    guardBox.finish(with: ms)
                case .failed(_), .cancelled:
                    timeoutWork.cancel()
                    connection.cancel()
                    guardBox.finish(with: nil)
                default:
                    break
                }
            }

            connection.start(queue: queue)
        }
    }

    /// Measures real HTTPS HEAD round-trip time using an isolated ephemeral session.
    private func measureHTTP(urlString: String) async -> Double? {
        guard let url = URL(string: urlString) else { return nil }

        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.timeoutIntervalForRequest = timeoutSeconds
        config.timeoutIntervalForResource = timeoutSeconds
        config.urlCache = nil

        let session = URLSession(configuration: config)
        defer {
            session.finishTasksAndInvalidate()
        }

        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.setValue("close", forHTTPHeaderField: "Connection")

        let startNs = DispatchTime.now().uptimeNanoseconds
        do {
            let (_, response) = try await session.data(for: request)
            guard response is HTTPURLResponse else { return nil }
            let elapsedNs = DispatchTime.now().uptimeNanoseconds - startNs
            return Double(elapsedNs) / 1_000_000.0
        } catch {
            return nil
        }
    }
}
