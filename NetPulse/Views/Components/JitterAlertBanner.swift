import SwiftUI

struct JitterAlertBanner: View {
    let jitterMs: Double
    let isOffline: Bool
    let strings: AppStrings

    var body: some View {
        let accent = isOffline ? NeonTheme.crimson : NeonTheme.amber
        let title = isOffline ? strings.offlineBannerTitle : strings.highJitterTitle
        let subtitle = isOffline ? nil : strings.highJitterMessage(jitterMs)
        let icon = isOffline ? "wifi.exclamationmark" : "exclamationmark.triangle.fill"

        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(accent.opacity(0.2))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(accent)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(accent.opacity(0.14))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(accent.opacity(0.65), lineWidth: 1)
                )
        )
        .shadow(color: accent.opacity(0.25), radius: 12, x: 0, y: 4)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}
