import SwiftUI

struct DiagnosticsView: View {
    @EnvironmentObject var settings: AppSettings
    @StateObject private var viewModel = DiagnosticsViewModel()
    @State private var showHapticsSheet = false

    var body: some View {
        let strings = settings.strings

        ZStack {
            LinearGradient(
                colors: [NeonTheme.backgroundTop, NeonTheme.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    TabHeaderView(
                        title: strings.diagnosticsTitle,
                        icon: "wrench.and.screwdriver.fill",
                        accent: NeonTheme.violet
                    )

                    // Summary Progress Card
                    GlassCard(accent: NeonTheme.cyan, cornerRadius: 22, padding: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(viewModel.passedCount) / \(viewModel.totalCount) \(strings.passedLabel)")
                                    .font(.headline.weight(.bold))
                                    .foregroundColor(NeonTheme.emerald)
                                if viewModel.failedCount > 0 {
                                    Text("\(viewModel.failedCount) \(strings.failedLabel)")
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(NeonTheme.crimson)
                                } else {
                                    Text(settings.t("اختر أي اختبار للبدء", "Tap any test below to run"))
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.65))
                                }
                            }

                            Spacer()

                            Button {
                                viewModel.resetAll()
                            } label: {
                                Text(strings.resetTestsButton)
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(NeonTheme.cyan)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        Capsule()
                                            .fill(NeonTheme.cyan.opacity(0.14))
                                            .overlay(Capsule().stroke(NeonTheme.cyan.opacity(0.45), lineWidth: 1))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Interactive Hardware Tests List
                    VStack(spacing: 10) {
                        ForEach(DiagnosticTestID.allCases) { testID in
                            let status = viewModel.status(for: testID)
                            Button {
                                handleTap(testID)
                            } label: {
                                GlassCard(accent: colorForStatus(status), cornerRadius: 18, padding: 14) {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(colorForStatus(status).opacity(0.16))
                                                .frame(width: 42, height: 42)
                                            Image(systemName: testID.icon)
                                                .font(.body.weight(.semibold))
                                                .foregroundColor(colorForStatus(status))
                                        }

                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(strings.testTitle(testID))
                                                .font(.subheadline.weight(.bold))
                                                .foregroundColor(.white)
                                            Text(strings.testSubtitle(testID))
                                                .font(.caption2)
                                                .foregroundColor(.white.opacity(0.65))
                                                .lineLimit(2)
                                        }

                                        Spacer()

                                        StatusPill(status: status, strings: strings)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if let bioMsg = viewModel.biometricMessage {
                        Text(bioMsg)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(NeonTheme.cyan)
                            .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
        }
        .fullScreenCover(item: $viewModel.activeTest) { test in
            switch test {
            case .deadPixels:
                DeadPixelTestView { result in
                    viewModel.setStatus(result, for: .deadPixels)
                }
                .environmentObject(settings)
            case .touchGrid:
                TouchGridTestView { result in
                    viewModel.setStatus(result, for: .touchGrid)
                }
                .environmentObject(settings)
            case .cameraFlash:
                CameraFlashTestView { result in
                    viewModel.setStatus(result, for: .cameraFlash)
                }
                .environmentObject(settings)
            case .audioMic:
                AudioMicTestView { result in
                    viewModel.setStatus(result, for: .audioMic)
                }
                .environmentObject(settings)
            case .gyroCompass:
                GyroCompassTestView { result in
                    viewModel.setStatus(result, for: .gyroCompass)
                }
                .environmentObject(settings)
            default:
                EmptyView()
            }
        }
        .sheet(isPresented: $showHapticsSheet) {
            HapticsTestSheet { result in
                viewModel.setStatus(result, for: .haptics)
            }
            .environmentObject(settings)
        }
    }

    private func handleTap(_ test: DiagnosticTestID) {
        switch test {
        case .biometrics:
            viewModel.runBiometricTest(language: settings.language)
        case .haptics:
            BiometricAndHapticHelper.triggerHeavyImpact()
            showHapticsSheet = true
        default:
            viewModel.activeTest = test
        }
    }

    private func colorForStatus(_ status: DiagnosticStatus) -> Color {
        switch status {
        case .pending: return NeonTheme.cyan
        case .passed: return NeonTheme.emerald
        case .failed: return NeonTheme.crimson
        }
    }
}

private struct StatusPill: View {
    let status: DiagnosticStatus
    let strings: AppStrings

    var body: some View {
        let (text, color): (String, Color) = {
            switch status {
            case .pending: return (strings.pendingLabel, .white.opacity(0.65))
            case .passed: return (strings.passedLabel, NeonTheme.emerald)
            case .failed: return (strings.failedLabel, NeonTheme.crimson)
            }
        }()

        Text(text)
            .font(.caption2.weight(.bold))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(color.opacity(0.14))
                    .overlay(Capsule().stroke(color.opacity(0.45), lineWidth: 1))
            )
    }
}

private struct HapticsTestSheet: View {
    @EnvironmentObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    let onResult: (DiagnosticStatus) -> Void

    var body: some View {
        let strings = settings.strings

        NavigationStack {
            ZStack {
                NeonTheme.backgroundTop.ignoresSafeArea()
                VStack(spacing: 16) {
                    Text(settings.t("اضغط الأزرار لاختبار نبضات محرك الاهتزاز", "Tap buttons to test Taptic Engine & Vibration"))
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)

                    HStack(spacing: 12) {
                        Button(settings.t("نبضة خفيفة", "Light Pulse")) {
                            BiometricAndHapticHelper.triggerLightImpact()
                        }
                        .font(.caption.weight(.bold))
                        .foregroundColor(NeonTheme.cyan)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(NeonTheme.cyan.opacity(0.15)))

                        Button(settings.t("نبضة قوية", "Heavy Pulse")) {
                            BiometricAndHapticHelper.triggerHeavyImpact()
                        }
                        .font(.caption.weight(.bold))
                        .foregroundColor(NeonTheme.violet)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(NeonTheme.violet.opacity(0.15)))

                        Button(settings.t("اهتزاز كامل", "Vibrate")) {
                            BiometricAndHapticHelper.triggerSystemVibrate()
                        }
                        .font(.caption.weight(.bold))
                        .foregroundColor(NeonTheme.amber)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(NeonTheme.amber.opacity(0.15)))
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
                .padding(20)
            }
            .navigationTitle(strings.testTitle(.haptics))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(strings.doneButton) { dismiss() }
                        .foregroundColor(NeonTheme.cyan)
                }
            }
        }
        .environment(\.layoutDirection, settings.language.layoutDirection)
        .preferredColorScheme(.dark)
    }
}
