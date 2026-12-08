import SwiftUI

struct NeonPingGaugeView: View {
    let currentPingMs: Double?
    let lastPingFailed: Bool
    let isMonitoring: Bool
    let selectedProtocol: PingProtocol
    let strings: AppStrings
    let onToggleMonitoring: () -> Void

    @State private var pulseActive = false

    private var accentColor: Color {
        if lastPingFailed {
            return NeonTheme.crimson
        }
        return NeonTheme.colorForLatency(currentPingMs)
    }

    private var gaugeProgress: Double {
        if lastPingFailed { return 1.0 }
        guard let ms = currentPingMs else { return 0.08 }
        // Maps 0..250ms into an intuitive arc sweep (clamped 0.12..1.0)
        return min(1.0, max(0.12, ms / 250.0))
    }

    var body: some View {
        GlassCard(accent: accentColor, cornerRadius: 28, padding: 20) {
            VStack(spacing: 16) {
                // Header status strip inside gauge card
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(isMonitoring ? NeonTheme.emerald : Color.white.opacity(0.35))
                            .frame(width: 8, height: 8)
                            .shadow(color: isMonitoring ? NeonTheme.emerald : .clear, radius: 6)
                        Text(isMonitoring ? strings.liveBadge : strings.pausedBadge)
                            .font(.caption2.weight(.bold))
                            .foregroundColor(isMonitoring ? NeonTheme.emerald : .white.opacity(0.65))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.white.opacity(0.06)))

                    Spacer()

                    Text(selectedProtocol.rawValue)
                        .font(.caption2.weight(.bold))
                        .foregroundColor(NeonTheme.cyan)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(NeonTheme.cyan.opacity(0.12))
                                .overlay(
                                    Capsule()
                                        .stroke(NeonTheme.cyan.opacity(0.35), lineWidth: 1)
                                )
                        )
                }

                // Circular Neon Gauge
                ZStack {
                    // Ambient outer glow
                    Circle()
                        .fill(accentColor.opacity(isMonitoring ? 0.16 : 0.08))
                        .frame(width: 196, height: 196)
                        .blur(radius: 18)
                        .scaleEffect(isMonitoring && pulseActive ? 1.06 : 0.96)

                    // Base track ring
                    Circle()
                        .stroke(Color.white.opacity(0.08), lineWidth: 14)
                        .frame(width: 184, height: 184)

                    // Inner fine tech ring
                    Circle()
                        .stroke(
                            accentColor.opacity(0.22),
                            style: StrokeStyle(lineWidth: 2, dash: [3, 6])
                        )
                        .frame(width: 156, height: 156)

                    // Active Neon Arc
                    Circle()
                        .trim(from: 0, to: gaugeProgress)
                        .stroke(
                            AngularGradient(
                                gradient: Gradient(colors: [
                                    accentColor.opacity(0.4),
                                    accentColor,
                                    NeonTheme.cyan
                                ]),
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 14, lineCap: .round)
                        )
                        .frame(width: 184, height: 184)
                        .rotationEffect(.degrees(-90))
                        .shadow(color: accentColor.opacity(0.7), radius: 10)
                        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: gaugeProgress)

                    // Center Numeric Readout
                    VStack(spacing: 4) {
                        Text(strings.pingTitle)
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.white.opacity(0.6))

                        if lastPingFailed {
                            Text(strings.timeoutText)
                                .font(.system(size: 28, weight: .heavy, design: .rounded))
                                .foregroundColor(NeonTheme.crimson)
                        } else if let ms = currentPingMs {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text("\(Int(ms.rounded()))")
                                    .font(.system(size: 46, weight: .heavy, design: .rounded))
                                    .foregroundColor(.white)
                                Text(strings.msUnit)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(accentColor)
                            }
                        } else {
                            Text("--")
                                .font(.system(size: 44, weight: .heavy, design: .rounded))
                                .foregroundColor(.white.opacity(0.55))
                        }

                        Text(lastPingFailed ? strings.timeoutText : strings.pingQualityLabel(ms: currentPingMs))
                            .font(.caption2.weight(.medium))
                            .foregroundColor(accentColor.opacity(0.95))
                            .multilineTextAlignment(.center)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .padding(.horizontal, 12)
                    }
                    .frame(width: 142)
                }
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                        pulseActive = true
                    }
                }

                // Start / Stop Live Monitoring CTA Button
                Button(action: onToggleMonitoring) {
                    HStack(spacing: 8) {
                        Image(systemName: isMonitoring ? "stop.circle.fill" : "play.circle.fill")
                            .font(.body.weight(.bold))
                        Text(isMonitoring ? strings.stopMonitoring : strings.startMonitoring)
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundColor(isMonitoring ? .white : NeonTheme.backgroundTop)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                isMonitoring
                                ? AnyShapeStyle(LinearGradient(
                                    colors: [NeonTheme.crimson.opacity(0.85), NeonTheme.crimson.opacity(0.6)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ))
                                : AnyShapeStyle(LinearGradient(
                                    colors: [NeonTheme.cyan, NeonTheme.emerald],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ))
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.white.opacity(0.25), lineWidth: 1)
                    )
                    .shadow(
                        color: (isMonitoring ? NeonTheme.crimson : NeonTheme.cyan).opacity(0.35),
                        radius: 12,
                        x: 0,
                        y: 4
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
