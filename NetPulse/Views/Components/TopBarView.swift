import SwiftUI

struct TopBarView: View {
    let connectionType: ConnectionType
    let isConnected: Bool
    let language: AppLanguage
    let strings: AppStrings
    let onToggleLanguage: () -> Void

    private var connectionColor: Color {
        switch connectionType {
        case .wifi: return NeonTheme.cyan
        case .cellular: return NeonTheme.emerald
        case .wired: return NeonTheme.violet
        case .other: return NeonTheme.cyan
        case .offline: return NeonTheme.crimson
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            // Connection interface badge via NWPathMonitor
            HStack(spacing: 6) {
                Circle()
                    .fill(connectionColor)
                    .frame(width: 7, height: 7)
                    .shadow(color: connectionColor, radius: 5)

                Image(systemName: connectionType.systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(connectionColor)

                Text(connectionType.localizedTitle(for: language))
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.92))
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(connectionColor.opacity(0.14))
                    .overlay(
                        Capsule()
                            .stroke(connectionColor.opacity(0.45), lineWidth: 1)
                    )
            )

            Spacer(minLength: 4)

            // App Name
            HStack(spacing: 6) {
                Image(systemName: "waveform.path.ecg")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [NeonTheme.cyan, NeonTheme.violet],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                Text(strings.appName)
                    .font(.headline.weight(.bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            // AR / EN Language Toggle
            Button(action: onToggleLanguage) {
                HStack(spacing: 4) {
                    Image(systemName: "globe")
                        .font(.caption.weight(.semibold))
                    Text(language.toggleLabel)
                        .font(.caption.weight(.bold))
                }
                .foregroundColor(NeonTheme.cyan)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.07))
                        .overlay(
                            Capsule()
                                .stroke(NeonTheme.cyan.opacity(0.5), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Switch Language")
        }
    }
}
