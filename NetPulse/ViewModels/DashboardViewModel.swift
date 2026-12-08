import Foundation
import SwiftUI
import Combine

@MainActor
final class DashboardViewModel: ObservableObject {
    // MARK: - Persisted Preferences
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Keys.language)
        }
    }

    @Published var selectedServer: ServerNode {
        didSet {
            UserDefaults.standard.set(selectedServer.id, forKey: Keys.serverId)
        }
    }

    @Published var selectedProtocol: PingProtocol {
        didSet {
            UserDefaults.standard.set(selectedProtocol.rawValue, forKey: Keys.pingProtocol)
        }
    }

    // MARK: - Live Telemetry State
    @Published private(set) var readings: [PingReading] = []
    @Published private(set) var currentPingMs: Double?
    @Published private(set) var lastPingFailed: Bool = false
    @Published private(set) var isMonitoring: Bool = false
    @Published private(set) var isMeasuringSingle: Bool = false

    @Published private(set) var connectionType: ConnectionType = .offline
    @Published private(set) var isNetworkAvailable: Bool = false
    @Published private(set) var thermalLevel: DeviceThermalLevel = .cool

    let maxReadings = 30
    let jitterAlertThresholdMs: Double = 30.0

    // MARK: - Services
    let networkMonitor = NetworkMonitorService()
    let thermalMonitor = ThermalMonitorService()
    private let pingService = PingService()

    private var cancellables = Set<AnyCancellable>()
    private var monitorTask: Task<Void, Never>?
    private var sampleCounter: Int = 0

    private enum Keys {
        static let language = "netpulse.language"
        static let serverId = "netpulse.serverId"
        static let pingProtocol = "netpulse.protocol"
    }

    init() {
        if let savedLang = UserDefaults.standard.string(forKey: Keys.language),
           let lang = AppLanguage(rawValue: savedLang) {
            self.language = lang
        } else {
            self.language = .arabic
        }

        let savedServerId = UserDefaults.standard.string(forKey: Keys.serverId)
        self.selectedServer = ServerNode.presets.first(where: { $0.id == savedServerId }) ?? ServerNode.presets[0]

        if let savedProto = UserDefaults.standard.string(forKey: Keys.pingProtocol),
           let proto = PingProtocol(rawValue: savedProto) {
            self.selectedProtocol = proto
        } else {
            self.selectedProtocol = .tcp
        }

        bindServices()
    }

    deinit {
        monitorTask?.cancel()
    }

    private func bindServices() {
        networkMonitor.$connectionType
            .receive(on: RunLoop.main)
            .assign(to: &$connectionType)

        networkMonitor.$isConnected
            .receive(on: RunLoop.main)
            .assign(to: &$isNetworkAvailable)

        thermalMonitor.$thermalLevel
            .receive(on: RunLoop.main)
            .assign(to: &$thermalLevel)
    }

    // MARK: - Computed Metrics
    var strings: AppStrings {
        AppStrings(language: language)
    }

    private var validLatencies: [Double] {
        readings.compactMap(\.latencyMs)
    }

    var minPingMs: Double? {
        validLatencies.min()
    }

    var avgPingMs: Double? {
        guard !validLatencies.isEmpty else { return nil }
        return validLatencies.reduce(0, +) / Double(validLatencies.count)
    }

    var maxPingMs: Double? {
        validLatencies.max()
    }

    /// Mean consecutive variation (jitter) in ms across successful samples.
    var jitterMs: Double? {
        guard !readings.isEmpty else { return nil }
        guard validLatencies.count >= 2 else { return 0.0 }
        var totalDelta = 0.0
        for i in 1..<validLatencies.count {
            totalDelta += abs(validLatencies[i] - validLatencies[i - 1])
        }
        return totalDelta / Double(validLatencies.count - 1)
    }

    var isHighJitter: Bool {
        (jitterMs ?? 0.0) > jitterAlertThresholdMs
    }

    /// Stability percentage derived from delivery ratio and jitter consistency.
    var stabilityPercent: Int? {
        guard !readings.isEmpty else { return nil }
        let successRatio = Double(validLatencies.count) / Double(readings.count)
        let baseScore = successRatio * 100.0
        let jitter = jitterMs ?? 0.0
        let jitterPenalty = min(40.0, max(0.0, (jitter - 5.0) * 0.65))
        let finalScore = max(0.0, min(100.0, baseScore - jitterPenalty))
        return Int(finalScore.rounded())
    }

    /// Overall connection quality score (%) for the live chart footer.
    var chartScorePercent: Int? {
        guard let avg = avgPingMs, let stability = stabilityPercent else {
            return readings.isEmpty ? nil : 0
        }
        let latencyPenalty = min(35.0, max(0.0, (avg - 40.0) * 0.22))
        let score = max(0.0, min(100.0, Double(stability) - latencyPenalty))
        return Int(score.rounded())
    }

    // MARK: - Actions
    func toggleLanguage() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            language = language.next
        }
    }

    func selectServer(_ server: ServerNode) {
        guard server.id != selectedServer.id else { return }
        selectedServer = server
        resetReadingsAndProbeIfActive()
    }

    func selectProtocol(_ proto: PingProtocol) {
        guard proto != selectedProtocol else { return }
        selectedProtocol = proto
        resetReadingsAndProbeIfActive()
    }

    func toggleMonitoring() {
        if isMonitoring {
            stopMonitoring()
        } else {
            startMonitoring()
        }
    }

    func startMonitoring() {
        guard !isMonitoring else { return }
        isMonitoring = true
        thermalMonitor.refresh()

        monitorTask?.cancel()
        monitorTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled && self.isMonitoring {
                await self.performSingleSample()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }

    func stopMonitoring() {
        isMonitoring = false
        monitorTask?.cancel()
        monitorTask = nil
    }

    func measureInstantPing() {
        guard !isMeasuringSingle else { return }
        isMeasuringSingle = true
        thermalMonitor.refresh()

        Task { [weak self] in
            guard let self else { return }
            await self.performSingleSample()
            self.isMeasuringSingle = false
        }
    }

    private func resetReadingsAndProbeIfActive() {
        readings.removeAll()
        currentPingMs = nil
        lastPingFailed = false
        sampleCounter = 0

        if isMonitoring {
            stopMonitoring()
            startMonitoring()
        } else {
            measureInstantPing()
        }
    }

    private func performSingleSample() async {
        let targetServer = selectedServer
        let proto = selectedProtocol
        let measuredMs = await pingService.measure(server: targetServer, method: proto)

        // Ignore stale measurement if user switched servers while in flight.
        guard targetServer.id == selectedServer.id && proto == selectedProtocol else {
            return
        }

        sampleCounter += 1
        let reading = PingReading(
            index: sampleCounter,
            timestamp: Date(),
            latencyMs: measuredMs,
            serverId: targetServer.id,
            protocolUsed: proto
        )

        withAnimation(.easeOut(duration: 0.25)) {
            currentPingMs = measuredMs
            lastPingFailed = (measuredMs == nil)
            readings.append(reading)
            if readings.count > maxReadings {
                readings.removeFirst(readings.count - maxReadings)
            }
        }
    }
}
