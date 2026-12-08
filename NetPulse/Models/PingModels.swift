import Foundation

/// Supported network measurement protocols.
enum PingProtocol: String, CaseIterable, Identifiable, Codable {
    case tcp = "TCP"
    case http = "HTTP"

    var id: String { rawValue }
}

/// Real server endpoints for latency and stability monitoring.
struct ServerNode: Identifiable, Hashable, Codable {
    let id: String
    let nameEN: String
    let nameAR: String
    let subtitleEN: String
    let subtitleAR: String
    let host: String
    let port: UInt16
    let httpsURL: String
    let regionTag: String
    let flag: String

    func localizedName(for language: AppLanguage) -> String {
        language == .arabic ? nameAR : nameEN
    }

    func localizedSubtitle(for language: AppLanguage) -> String {
        language == .arabic ? subtitleAR : subtitleEN
    }

    static let presets: [ServerNode] = [
        ServerNode(
            id: "cloudflare",
            nameEN: "Cloudflare",
            nameAR: "كلاود فلير",
            subtitleEN: "1.1.1.1 • Global Anycast",
            subtitleAR: "1.1.1.1 • عالمي فائق السرعة",
            host: "1.1.1.1",
            port: 443,
            httpsURL: "https://1.1.1.1/cdn-cgi/trace",
            regionTag: "ANYCAST",
            flag: "🌐"
        ),
        ServerNode(
            id: "google",
            nameEN: "Google DNS",
            nameAR: "جوجل DNS",
            subtitleEN: "8.8.8.8 • Global Edge",
            subtitleAR: "8.8.8.8 • خادم جوجل العالمي",
            host: "8.8.8.8",
            port: 443,
            httpsURL: "https://8.8.8.8",
            regionTag: "GLOBAL",
            flag: "🔵"
        ),
        ServerNode(
            id: "eu-frankfurt",
            nameEN: "EU Gaming • Frankfurt",
            nameAR: "أوروبا للألعاب • فرانكفورت",
            subtitleEN: "Germany • Central Europe",
            subtitleAR: "ألمانيا • وسط أوروبا",
            host: "dynamodb.eu-central-1.amazonaws.com",
            port: 443,
            httpsURL: "https://dynamodb.eu-central-1.amazonaws.com",
            regionTag: "EU-DE",
            flag: "🇩🇪"
        ),
        ServerNode(
            id: "eu-london",
            nameEN: "EU Gaming • London",
            nameAR: "أوروبا للألعاب • لندن",
            subtitleEN: "UK • Western Europe",
            subtitleAR: "بريطانيا • غرب أوروبا",
            host: "dynamodb.eu-west-2.amazonaws.com",
            port: 443,
            httpsURL: "https://dynamodb.eu-west-2.amazonaws.com",
            regionTag: "EU-UK",
            flag: "🇬🇧"
        ),
        ServerNode(
            id: "eu-paris",
            nameEN: "EU Gaming • Paris",
            nameAR: "أوروبا للألعاب • باريس",
            subtitleEN: "France • Western Europe",
            subtitleAR: "فرنسا • غرب أوروبا",
            host: "dynamodb.eu-west-3.amazonaws.com",
            port: 443,
            httpsURL: "https://dynamodb.eu-west-3.amazonaws.com",
            regionTag: "EU-FR",
            flag: "🇫🇷"
        )
    ]
}

/// A single latency sample recorded during monitoring.
struct PingReading: Identifiable, Equatable {
    let id = UUID()
    let index: Int
    let timestamp: Date
    let latencyMs: Double?
    let serverId: String
    let protocolUsed: PingProtocol

    var isSuccess: Bool {
        latencyMs != nil
    }
}

/// Current network interface type reported by NWPathMonitor.
enum ConnectionType: Equatable {
    case wifi
    case cellular
    case wired
    case other
    case offline

    func localizedTitle(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.wifi, .arabic): return "واي فاي (Wi-Fi)"
        case (.wifi, .english): return "Wi-Fi"
        case (.cellular, .arabic): return "بيانات الجوال"
        case (.cellular, .english): return "Cellular"
        case (.wired, .arabic): return "سلكي (Ethernet)"
        case (.wired, .english): return "Wired"
        case (.other, .arabic): return "متصل"
        case (.other, .english): return "Connected"
        case (.offline, .arabic): return "غير متصل"
        case (.offline, .english): return "Offline"
        }
    }

    var systemImage: String {
        switch self {
        case .wifi: return "wifi"
        case .cellular: return "antenna.radiowaves.left.and.right"
        case .wired: return "cable.connector"
        case .other: return "network"
        case .offline: return "wifi.slash"
        }
    }
}

/// Thermal classification mapped directly from ProcessInfo.ThermalState.
enum DeviceThermalLevel: Equatable {
    case cool       // .nominal
    case normal     // .fair
    case warm       // .serious
    case hot        // .critical

    init(state: ProcessInfo.ThermalState) {
        switch state {
        case .nominal:
            self = .cool
        case .fair:
            self = .normal
        case .serious:
            self = .warm
        case .critical:
            self = .hot
        @unknown default:
            self = .normal
        }
    }

    func localizedTitle(for language: AppLanguage) -> String {
        switch (self, language) {
        case (.cool, .arabic): return "بارد"
        case (.cool, .english): return "Cool"
        case (.normal, .arabic): return "طبيعي"
        case (.normal, .english): return "Normal"
        case (.warm, .arabic): return "دافئ"
        case (.warm, .english): return "Warm"
        case (.hot, .arabic): return "ساخن"
        case (.hot, .english): return "Hot"
        }
    }

    var systemImage: String {
        switch self {
        case .cool: return "snowflake"
        case .normal: return "thermometer.medium"
        case .warm: return "thermometer.high"
        case .hot: return "flame.fill"
        }
    }
}
