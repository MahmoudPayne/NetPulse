import SwiftUI
import AVFoundation

@MainActor
final class CameraPreviewController: ObservableObject {
    @Published var isUsingFront = false
    @Published var isTorchOn = false
    @Published var permissionDenied = false

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "com.netpulse.camera")

    func start() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            configureSession(front: isUsingFront)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    if granted {
                        self.configureSession(front: self.isUsingFront)
                    } else {
                        self.permissionDenied = true
                    }
                }
            }
        default:
            permissionDenied = true
        }
    }

    func stop() {
        setTorch(false)
        let capSession = session
        sessionQueue.async {
            if capSession.isRunning {
                capSession.stopRunning()
            }
        }
    }

    func switchCamera() {
        isUsingFront.toggle()
        if isUsingFront { isTorchOn = false }
        configureSession(front: isUsingFront)
    }

    func toggleTorch() {
        setTorch(!isTorchOn)
    }

    private func setTorch(_ enable: Bool) {
        guard !isUsingFront,
              let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              device.hasTorch else {
            isTorchOn = false
            return
        }
        do {
            try device.lockForConfiguration()
            device.torchMode = enable ? .on : .off
            device.unlockForConfiguration()
            isTorchOn = enable
        } catch {
            isTorchOn = false
        }
    }

    private func configureSession(front: Bool) {
        let capSession = session
        let position: AVCaptureDevice.Position = front ? .front : .back

        sessionQueue.async {
            capSession.beginConfiguration()
            capSession.sessionPreset = .high

            for input in capSession.inputs {
                capSession.removeInput(input)
            }

            if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
               let input = try? AVCaptureDeviceInput(device: device),
               capSession.canAddInput(input) {
                capSession.addInput(input)
            }

            capSession.commitConfiguration()
            if !capSession.isRunning {
                capSession.startRunning()
            }
        }
    }
}

private struct CameraLayerView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {}

    final class PreviewUIView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

struct CameraFlashTestView: View {
    @EnvironmentObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    @StateObject private var controller = CameraPreviewController()
    let onResult: (DiagnosticStatus) -> Void

    var body: some View {
        let strings = settings.strings

        NavigationStack {
            ZStack {
                NeonTheme.backgroundTop.ignoresSafeArea()

                VStack(spacing: 16) {
                    if controller.permissionDenied {
                        GlassCard(accent: NeonTheme.crimson, cornerRadius: 20, padding: 20) {
                            Text(settings.t("يرجى السماح بصلاحية الكاميرا من الإعدادات لإتمام الاختبار.", "Please allow Camera permission in Settings to run this test."))
                                .font(.subheadline)
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                    } else {
                        CameraLayerView(session: controller.session)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .stroke(NeonTheme.cyan.opacity(0.6), lineWidth: 1.5)
                            )
                            .padding(.horizontal, 16)
                    }

                    HStack(spacing: 12) {
                        Button {
                            controller.switchCamera()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.triangle.2.circlepath.camera.fill")
                                Text(controller.isUsingFront
                                     ? settings.t("الكاميرا الأمامية", "Front Camera")
                                     : settings.t("الكاميرا الخلفية", "Back Camera"))
                                    .font(.caption.weight(.bold))
                            }
                            .foregroundColor(NeonTheme.cyan)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(NeonTheme.cyan.opacity(0.15)))
                        }

                        Button {
                            controller.toggleTorch()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: controller.isTorchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                                Text(settings.t("الفلاش", "Flash / Torch"))
                                    .font(.caption.weight(.bold))
                            }
                            .foregroundColor(controller.isTorchOn ? NeonTheme.backgroundTop : NeonTheme.amber)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(controller.isTorchOn ? NeonTheme.amber : NeonTheme.amber.opacity(0.15))
                            )
                        }
                        .disabled(controller.isUsingFront)
                    }
                    .padding(.horizontal, 16)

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
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
                .padding(.top, 10)
            }
            .navigationTitle(strings.testTitle(.cameraFlash))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(strings.doneButton) { dismiss() }
                        .foregroundColor(NeonTheme.cyan)
                }
            }
        }
        .onAppear { controller.start() }
        .onDisappear { controller.stop() }
        .environment(\.layoutDirection, settings.language.layoutDirection)
        .preferredColorScheme(.dark)
    }
}
