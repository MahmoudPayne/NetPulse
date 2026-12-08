import SwiftUI

struct MetricsGridView: View {
    let stabilityPercent: Int?
    let jitterMs: Double?
    let isHighJitter: Bool
    let thermalLevel: DeviceThermalLevel
    let selectedServer: ServerNode
    let language: AppLanguage
    let strings: AppStrings
    let onTapServer: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var stabilityAccent: Color {
        guard let stabilityPercent else { return NeonTheme.cyan }
        if stabilityPercent >= 85 { return NeonTheme.emerald }
        if stabilityPercent >= 60 { return NeonTheme.amber }
        return NeonTheme.crimson
    }

    private var jitterAccent: Color {
        guard let jitterMs else { return NeonTheme.cyan }
        if jitterMs > 30 { return NeonTheme.crimson }
        if jitterMs > 15 { return NeonTheme.amber }
        return NeonTheme.cyan
    }

    private var thermalSubtitle: String {
        switch thermalLevel {
        case .cool: return strings.thermalSubNominal
        case .normal: return strings.thermalSubFair
        case .warm: return strings.thermalSubSerious
        case .hot: return strings.thermalSubCritical
        }
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            // Card 1: Stability %
            MetricCardItem(
                title: strings.stabilityTitle,
                value: stabilityPercent.map { "\($0)%" } ?? "--%",
                subtitle: nil,
                icon: "checkmark.shield.fill",
                accent: stabilityAccent
            )

            // Card 2: Jitter ms
            MetricCardItem(
                title: strings.jitterTitle,
                value: jitterMs.map { String(format: "%.1f ms", $0) } ?? "-- ms",
                subtitle: isHighJitter ? "!" : nil,
                icon: "waveform.path",
                accent: jitterAccent
            )

            // Card 3: Thermal State (ProcessInfo.thermalState)
            MetricCardItem(
                title: strings.thermalTitle,
                value: thermalLevel.localizedTitle(for: language),
                subtitle: thermalSubtitle,
                icon: thermalLevel.systemImage,
                accent: NeonTheme.colorForThermal(thermalLevel)
            )

            // Card 4: Selected Server (Tappable to switch)
            Button(action: onTapServer) {
                GlassCard(accent: NeonTheme.violet, cornerRadius: 20, padding: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "server.rack")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(NeonTheme.violet)
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2.weight(.bold))
                                .foregroundColor(.white.opacity(0.6))
                        }

                        Text(strings.serverTitle)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.65))

                        HStack(spacing: 5) {
                            Text(selectedServer.flag)
                                .font(.subheadline)
                            Text(selectedServer.localizedName(for: language))
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }

                        Text(strings.tapToChange)
                            .font(.caption2.weight(.medium))
                            .foregroundColor(NeonTheme.violet.opacity(0.95))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
                }
            }
            .buttonStyle(.plain)
        }
    }
}

private struct MetricCardItem: View {
    let title: String
    let value: String
    let subtitle: String?
    let icon: String
    let accent: Color

    var body: some View {
        GlassCard(accent: accent, cornerRadius: 20, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(accent)
                    Spacer()
                    Circle()
                        .fill(accent.opacity(0.85))
                        .frame(width: 6, height: 6)
                        .shadow(color: accent, radius: 4)
                }

                Text(title)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.65))

                Text(value)
                    .font(.title3.weight(.bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                if let subtitle {
                    Text(subtitle)
                        .font(.caption2.weight(.medium))
                        .foregroundColor(accent.opacity(0.95))
                        .lineLimit(1)
                } else {
                    Text(" ")
                        .font(.caption2)
                        .hidden()
                }
            }
            .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
        }
    }
}
