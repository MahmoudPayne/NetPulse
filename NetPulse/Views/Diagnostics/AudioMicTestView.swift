import SwiftUI

struct AudioMicTestView: View {
    @EnvironmentObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    @StateObject private var audio = AudioMicController()
    let onResult: (DiagnosticStatus) -> Void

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
                    // Stereo Speaker Controls
                    GlassCard(accent: NeonTheme.cyan, cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(settings.t("اختبار السماعات (يمين / يسار)", "Stereo Speaker Test (Left / Right)"))
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)

                            HStack(spacing: 12) {
                                Button {
                                    audio.playStereoTone(pan: -1.0, label: "L")
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: "speaker.wave.2.fill")
                                            .font(.title2)
                                        Text(settings.t("السماعة اليسرى / العلوية", "Left Channel"))
                                            .font(.caption.weight(.bold))
                                    }
                                    .foregroundColor(audio.playingChannel == "L" ? NeonTheme.backgroundTop : NeonTheme.cyan)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16)
                                            .fill(audio.playingChannel == "L" ? NeonTheme.cyan : NeonTheme.cyan.opacity(0.14))
                                    )
                                }

                                Button {
                                    audio.playStereoTone(pan: 1.0, label: "R")
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: "speaker.wave.2.fill")
                                            .font(.title2)
                                        Text(settings.t("السماعة اليمنى / السفلية", "Right Channel"))
                                            .font(.caption.weight(.bold))
                                    }
                                    .foregroundColor(audio.playingChannel == "R" ? NeonTheme.backgroundTop : NeonTheme.violet)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16)
                                            .fill(audio.playingChannel == "R" ? NeonTheme.violet : NeonTheme.violet.opacity(0.14))
                                    )
                                }
                            }
                        }
                    }

                    // Live Microphone Meter
                    GlassCard(accent: NeonTheme.emerald, cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(settings.t("مؤشر المايكروفون الحي", "Live Microphone Level"))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.white)
                                Spacer()
                                Button {
                                    if audio.isMicActive {
                                        audio.stopMicMeter()
                                    } else {
                                        audio.startMicMeter()
                                    }
                                } label: {
                                    Text(audio.isMicActive
                                         ? settings.t("إيقاف", "Stop")
                                         : settings.t("تشغيل المايك", "Start Mic"))
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(audio.isMicActive ? .white : NeonTheme.backgroundTop)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(audio.isMicActive ? NeonTheme.crimson : NeonTheme.emerald))
                                }
                            }

                            if audio.micPermissionDenied {
                                Text(settings.t("يرجى السماح بصلاحية المايكروفون من الإعدادات.", "Please enable Microphone permission in Settings."))
                                    .font(.caption)
                                    .foregroundColor(NeonTheme.crimson)
                            } else {
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule()
                                            .fill(Color.white.opacity(0.08))
                                            .frame(height: 18)
                                        Capsule()
                                            .fill(
                                                LinearGradient(
                                                    colors: [NeonTheme.emerald, NeonTheme.cyan, NeonTheme.amber],
                                                    startPoint: .leading,
                                                    endPoint: .trailing
                                                )
                                            )
                                            .frame(width: max(8, geo.size.width * CGFloat(audio.micLevel)), height: 18)
                                            .animation(.easeOut(duration: 0.08), value: audio.micLevel)
                                    }
                                }
                                .frame(height: 18)

                                Text(settings.t("تحدث بالقرب من المايكروفون لملاحظة حركة المؤشر", "Speak near the microphone to see real-time input levels"))
                                    .font(.caption2)
                                    .foregroundColor(.white.opacity(0.65))
                            }
                        }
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
            .navigationTitle(strings.testTitle(.audioMic))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(strings.doneButton) { dismiss() }
                        .foregroundColor(NeonTheme.cyan)
                }
            }
        }
        .onDisappear {
            audio.stopTone()
            audio.stopMicMeter()
        }
        .environment(\.layoutDirection, settings.language.layoutDirection)
        .preferredColorScheme(.dark)
    }
}
