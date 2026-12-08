import SwiftUI

struct TabHeaderView: View {
    let title: String
    let icon: String
    let accent: Color
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(accent)
                Text(title)
                    .font(.title3.weight(.bold))
                    .foregroundColor(.white)
            }

            Spacer()

            Button(action: { settings.toggleLanguage() }) {
                HStack(spacing: 4) {
                    Image(systemName: "globe")
                        .font(.caption.weight(.semibold))
                    Text(settings.language.toggleLabel)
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
        }
    }
}
