import SwiftUI

/// Centralized Dark Neon Glassmorphism color tokens.
enum NeonTheme {
    static let backgroundTop = Color(red: 0.03, green: 0.05, blue: 0.10)
    static let backgroundBottom = Color(red: 0.06, green: 0.09, blue: 0.18)

    static let cyan = Color(red: 0.0, green: 0.92, blue: 1.0)
    static let emerald = Color(red: 0.12, green: 0.95, blue: 0.62)
    static let amber = Color(red: 1.0, green: 0.72, blue: 0.15)
    static let crimson = Color(red: 1.0, green: 0.24, blue: 0.48)
    static let violet = Color(red: 0.56, green: 0.36, blue: 1.0)

    static func colorForLatency(_ ms: Double?) -> Color {
        guard let ms else { return cyan }
        switch ms {
        case ..<45: return emerald
        case ..<90: return cyan
        case ..<150: return amber
        default: return crimson
        }
    }

    static func colorForThermal(_ level: DeviceThermalLevel) -> Color {
        switch level {
        case .cool: return cyan
        case .normal: return emerald
        case .warm: return amber
        case .hot: return crimson
        }
    }
}

/// Reusable frosted-glass card with subtle neon border glow.
struct GlassCard<Content: View>: View {
    var accent: Color = NeonTheme.cyan
    var cornerRadius: CGFloat = 20
    var padding: CGFloat = 14
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color.white.opacity(0.055))
                        .background(
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .fill(.ultraThinMaterial)
                                .opacity(0.45)
                        )

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    accent.opacity(0.12),
                                    Color.clear,
                                    Color.white.opacity(0.02)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                accent.opacity(0.55),
                                Color.white.opacity(0.12),
                                accent.opacity(0.18)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: accent.opacity(0.12), radius: 14, x: 0, y: 6)
    }
}
