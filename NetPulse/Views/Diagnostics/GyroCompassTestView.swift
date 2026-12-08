import SwiftUI

struct GyroCompassTestView: View {
    @EnvironmentObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    @StateObject private var motion = GyroCompassController()
    let onResult: (DiagnosticStatus) -> Void

    private var bubbleOffset: CGSize {
        let maxOffset: CGFloat = 54
        let dx = CGFloat(max(-1.0, min(1.0, motion.rollDeg / 45.0))) * maxOffset
        let dy = CGFloat(max(-1.0, min(1.0, motion.pitchDeg / 45.0))) * maxOffset
        return CGSize(width: dx, height: dy)
    }

    var body: some View {
        let strings = settings.strings

        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [NeonTheme.backgroundTop, NeonTheme.backgroundBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 16) {
                    // Gyroscope Bubble Horizon
                    GlassCard(accent: NeonTheme.cyan, cornerRadius: 24, padding: 18) {
                        VStack(spacing: 12) {
                            Text(settings.t("ميزان الجيروسكوب الحي", "Live Gyroscope Level"))
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)

                            ZStack {
                                Circle()
                                    .stroke(NeonTheme.cyan.opacity(0.35), lineWidth: 2)
                                    .frame(width: 140, height: 140)
                                Circle()
                                    .stroke(Color.white.opacity(0.15), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                    .frame(width: 50, height: 50)
                                Circle()
                                    .fill(NeonTheme.emerald)
                                    .frame(width: 24, height: 24)
                                    .shadow(color: NeonTheme.emerald, radius: 8)
                                    .offset(bubbleOffset)
                            }

                            HStack(spacing: 16) {
                                AxisBadge(label: "Pitch", value: String(format: "%.1f°", motion.pitchDeg), color: NeonTheme.cyan)
                                AxisBadge(label: "Roll", value: String(format: "%.1f°", motion.rollDeg), color: NeonTheme.emerald)
                                AxisBadge(label: "Yaw", value: String(format: "%.1f°", motion.yawDeg), color: NeonTheme.violet)
                            }
                        }
                    }

                    // Magnetic Compass Heading
                    GlassCard(accent: NeonTheme.violet, cornerRadius: 24, padding: 18) {
                        VStack(spacing: 10) {
                            Text(settings.t("البوصلة المغناطيسية", "Magnetic Compass"))
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)

                            ZStack {
                                Circle()
                                    .stroke(NeonTheme.violet.opacity(0.4), lineWidth: 3)
                                    .frame(width: 110, height: 110)

                                Image(systemName: "location.north.fill")
                                    .font(.system(size: 36))
                                    .foregroundColor(NeonTheme.cyan)
                                    .rotationEffect(.degrees(-motion.headingDeg))
                                    .shadow(color: NeonTheme.cyan.opacity(0.7), radius: 8)
                            }

                            Text(String(format: "%.0f°", motion.headingDeg))
                                .font(.title2.weight(.heavy))
                                .foregroundColor(NeonTheme.cyan)
                        }
                        .frame(maxWidth: .infinity)
                    }

                    Spacer()

                    HStack(spacing: 12) {
                        Button {
                            onResult(.failed)
                            dismiss()
                        } label: {
                            Text(strings.markFail)
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 14).fill(NeonTheme.crimson))
                        }

                        Button {
                            onResult(.passed)
                            dismiss()
                        } label: {
                            Text(strings.markPass)
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(NeonTheme.backgroundTop)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 14).fill(NeonTheme.emerald))
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle(strings.testTitle(.gyroCompass))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(strings.doneButton) { dismiss() }
                        .foregroundColor(NeonTheme.cyan)
                }
            }
        }
        .onAppear { motion.start() }
        .onDisappear { motion.stop() }
        .environment(\.layoutDirection, settings.language.layoutDirection)
        .preferredColorScheme(.dark)
    }
}

private struct AxisBadge: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.white.opacity(0.6))
            Text(value)
                .font(.caption.weight(.bold))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
    }
}
