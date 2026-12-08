import Foundation

enum SpeedTestPhase: Equatable {
    case idle
    case testingDownload
    case testingUpload
    case completed
    case failed(String)
}

struct PublicIPInfo: Codable, Equatable {
    let ip: String
    let city: String?
    let country: String?
    let isp: String?

    var locationDisplay: String {
        [city, country].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

enum SignalProximityLevel: Equatable {
    case unknown
    case excellent   // < 4ms
    case good        // 4..<12ms
    case fair        // 12..<30ms
    case weak        // >= 30ms

    init(gatewayPingMs: Double?) {
        guard let ms = gatewayPingMs else {
            self = .unknown
            return
        }
        switch ms {
        case ..<4.0: self = .excellent
        case ..<12.0: self = .good
        case ..<30.0: self = .fair
        default: self = .weak
        }
    }
}

struct LANDevice: Identifiable, Hashable {
    var id: String { ipAddress.isEmpty ? name : ipAddress }
    let ipAddress: String
    var name: String
    var serviceTag: String
    var latencyMs: Double?
    var isCurrentDevice: Bool = false
    var isGateway: Bool = false
}

struct LocalNetworkInterfaceInfo: Equatable {
    let localIP: String?
    let subnetMask: String?
    let interfaceName: String?
}
