import Foundation
import SwiftUI
import UIKit

@MainActor
final class WifiProViewModel: ObservableObject {
    // MARK: - Speed Test State
    @Published private(set) var speedPhase: SpeedTestPhase = .idle
    @Published private(set) var liveMbps: Double = 0.0
    @Published private(set) var downloadMbps: Double?
    @Published private(set) var uploadMbps: Double?

    // MARK: - Network Details
    @Published private(set) var publicInfo: PublicIPInfo?
    @Published private(set) var isLoadingNetworkInfo: Bool = false
    @Published private(set) var localIP: String?
    @Published private(set) var gatewayIP: String?
    @Published private(set) var gatewayPingMs: Double?
    @Published private(set) var signalProximity: SignalProximityLevel = .unknown

    // MARK: - LAN Scanner
    @Published private(set) var lanDevices: [LANDevice] = []
    @Published private(set) var isScanningLAN: Bool = false

    // MARK: - Router Admin Input
    @Published var customRouterAddress: String = "192.168.1.1"
    @Published var activeRouterURL: URL?
    @Published var showSafariSheet: Bool = false

    // MARK: - Encrypted DNS (DoH) Generator
    @Published var selectedDoHPreset: DoHPreset = .cloudflare
    @Published var generatedProfileURL: URL?
    @Published var showShareSheet: Bool = false
    @Published var dohErrorMessage: String?

    private let speedService = SpeedTestService()
    private let publicIPService = PublicIPService()
    private let lanService = LanScannerService()
    private let dohService = DoHProfileService()
    private var speedTask: Task<Void, Never>?

    var isTestingSpeed: Bool {
        speedPhase == .testingDownload || speedPhase == .testingUpload
    }

    func loadNetworkInfo() {
        guard !isLoadingNetworkInfo else { return }
        isLoadingNetworkInfo = true

        Task {
            let localInfo = lanService.getLocalInterfaceInfo()
            self.localIP = localInfo.localIP

            async let publicTask = publicIPService.fetchPublicInfo()
            async let gwTask = lanService.detectGatewayAndPing(localIP: localInfo.localIP)

            let (pub, gwResult) = await (publicTask, gwTask)
            self.publicInfo = pub
            self.gatewayIP = gwResult.gatewayIP
            self.gatewayPingMs = gwResult.pingMs
            self.signalProximity = SignalProximityLevel(gatewayPingMs: gwResult.pingMs)
            if let gw = gwResult.gatewayIP {
                self.customRouterAddress = gw
            }
            self.isLoadingNetworkInfo = false
        }
    }

    func toggleSpeedTest() {
        if isTestingSpeed {
            stopSpeedTest()
        } else {
            startSpeedTest()
        }
    }

    func startSpeedTest() {
        speedTask?.cancel()
        downloadMbps = nil
        uploadMbps = nil
        liveMbps = 0.0
        speedPhase = .testingDownload

        speedTask = Task {
            do {
                let dl = try await speedService.measureDownloadMbps { [weak self] mbps in
                    Task { @MainActor in
                        self?.liveMbps = mbps
                    }
                }
                guard !Task.isCancelled else { return }
                self.downloadMbps = dl
                self.liveMbps = 0.0
                self.speedPhase = .testingUpload

                let ul = try await speedService.measureUploadMbps { [weak self] mbps in
                    Task { @MainActor in
                        self?.liveMbps = mbps
                    }
                }
                guard !Task.isCancelled else { return }
                self.uploadMbps = ul
                self.liveMbps = ul
                self.speedPhase = .completed
            } catch is CancellationError {
                self.speedPhase = .idle
                self.liveMbps = 0.0
            } catch {
                self.speedPhase = .failed(error.localizedDescription)
                self.liveMbps = 0.0
            }
        }
    }

    func stopSpeedTest() {
        speedTask?.cancel()
        speedService.cancel()
        speedPhase = .idle
        liveMbps = 0.0
    }

    func scanLAN() {
        guard !isScanningLAN else { return }
        isScanningLAN = true

        Task {
            let localInfo = lanService.getLocalInterfaceInfo()
            self.localIP = localInfo.localIP
            if self.gatewayIP == nil {
                let gw = await lanService.detectGatewayAndPing(localIP: localInfo.localIP)
                self.gatewayIP = gw.gatewayIP
                self.gatewayPingMs = gw.pingMs
                self.signalProximity = SignalProximityLevel(gatewayPingMs: gw.pingMs)
            }
            let devices = await lanService.scanLAN(localIP: localInfo.localIP, gatewayIP: self.gatewayIP)
            self.lanDevices = devices
            self.isScanningLAN = false
        }
    }

    func normalizedRouterURL(from raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return URL(string: trimmed)
        }
        return URL(string: "http://\(trimmed)")
    }

    func openInAppSafari(_ rawAddress: String) {
        guard let url = normalizedRouterURL(from: rawAddress) else { return }
        activeRouterURL = url
        showSafariSheet = true
    }

    func openInExternalSafari(_ rawAddress: String) {
        guard let url = normalizedRouterURL(from: rawAddress) else { return }
        UIApplication.shared.open(url)
    }

    func generateAndShareDoHProfile() {
        dohErrorMessage = nil
        do {
            let url = try dohService.generateMobileConfigFile(for: selectedDoHPreset)
            generatedProfileURL = url
            showShareSheet = true
        } catch {
            dohErrorMessage = error.localizedDescription
        }
    }
}
