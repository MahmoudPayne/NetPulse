import Foundation

enum DiagnosticStatus: String, Codable, Equatable {
    case pending
    case passed
    case failed
}

enum DiagnosticTestID: String, CaseIterable, Identifiable, Codable {
    case deadPixels
    case touchGrid
    case cameraFlash
    case audioMic
    case biometrics
    case haptics
    case gyroCompass

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .deadPixels: return "square.grid.3x3.fill"
        case .touchGrid: return "hand.draw.fill"
        case .cameraFlash: return "camera.aperture"
        case .audioMic: return "speaker.wave.3.fill"
        case .biometrics: return "faceid"
        case .haptics: return "iphone.radiowaves.left.and.right"
        case .gyroCompass: return "safari.fill"
        }
    }
}
