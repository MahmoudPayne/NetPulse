import Foundation
import Combine

/// Observes real-time device thermal state using ProcessInfo.thermalState.
@MainActor
final class ThermalMonitorService: ObservableObject {
    @Published private(set) var thermalLevel: DeviceThermalLevel

    private var observer: NSObjectProtocol?

    init() {
        self.thermalLevel = DeviceThermalLevel(state: ProcessInfo.processInfo.thermalState)
        observer = NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            let current = ProcessInfo.processInfo.thermalState
            Task { @MainActor [weak self] in
                self?.thermalLevel = DeviceThermalLevel(state: current)
            }
        }
    }

    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    func refresh() {
        thermalLevel = DeviceThermalLevel(state: ProcessInfo.processInfo.thermalState)
    }
}
