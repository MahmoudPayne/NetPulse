import Foundation
import Network
import Combine

/// Observes live network reachability and active interface type using NWPathMonitor.
@MainActor
final class NetworkMonitorService: ObservableObject {
    @Published private(set) var connectionType: ConnectionType = .offline
    @Published private(set) var isConnected: Bool = false

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.netpulse.pathmonitor", qos: .utility)

    init() {
        start()
    }

    deinit {
        monitor.cancel()
    }

    private func start() {
        monitor.pathUpdateHandler = { [weak self] path in
            let type: ConnectionType
            if path.status != .satisfied {
                type = .offline
            } else if path.usesInterfaceType(.wifi) {
                type = .wifi
            } else if path.usesInterfaceType(.cellular) {
                type = .cellular
            } else if path.usesInterfaceType(.wiredEthernet) {
                type = .wired
            } else {
                type = .other
            }

            let connected = (path.status == .satisfied)
            Task { @MainActor [weak self] in
                self?.connectionType = type
                self?.isConnected = connected
            }
        }
        monitor.start(queue: queue)
    }
}
