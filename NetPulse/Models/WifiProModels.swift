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

enum DoHPreset: String, CaseIterable, Identifiable {
    case cloudflare
    case google
    case adguard

    var id: String { rawValue }

    var titleEN: String {
        switch self {
        case .cloudflare: return "Cloudflare (1.1.1.1)"
        case .google: return "Google (8.8.8.8)"
        case .adguard: return "AdGuard DNS"
        }
    }

    var titleAR: String {
        switch self {
        case .cloudflare: return "Cloudflare (1.1.1.1)"
        case .google: return "Google (8.8.8.8)"
        case .adguard: return "AdGuard DNS"
        }
    }

    var subtitleEN: String {
        switch self {
        case .cloudflare: return "Fastest gaming latency"
        case .google: return "Reliable global DNS"
        case .adguard: return "Blocks ads & trackers"
        }
    }

    var subtitleAR: String {
        switch self {
        case .cloudflare: return "أسرع استجابة للألعاب"
        case .google: return "استقرار عالمي موثوق"
        case .adguard: return "حجب الإعلانات والتتبع"
        }
    }

    var dohURL: String {
        switch self {
        case .cloudflare: return "https://cloudflare-dns.com/dns-query"
        case .google: return "https://dns.google/dns-query"
        case .adguard: return "https://dns.adguard-dns.com/dns-query"
        }
    }

    var serverAddresses: [String] {
        switch self {
        case .cloudflare:
            return ["1.1.1.1", "1.0.0.1", "2606:4700:4700::1111", "2606:4700:4700::1001"]
        case .google:
            return ["8.8.8.8", "8.8.4.4", "2001:4860:4860::8888", "2001:4860:4860::8844"]
        case .adguard:
            return ["94.140.14.14", "94.140.15.15", "2a10:50c0::ad1:ff", "2a10:50c0::ad2:ff"]
        }
    }

    var fileName: String {
        switch self {
        case .cloudflare: return "NetPulse-Cloudflare-DoH.mobileconfig"
        case .google: return "NetPulse-Google-DoH.mobileconfig"
        case .adguard: return "NetPulse-AdGuard-DoH.mobileconfig"
        }
    }
}
