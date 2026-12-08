import Foundation
import AVFoundation
import LocalAuthentication
import CoreMotion
import UIKit
import AudioToolbox
import Combine

/// Handles stereo audio generation, microphone RMS metering, biometrics, haptics, and motion/compass telemetry.
@MainActor
final class AudioMicController: ObservableObject {
    @Published private(set) var micLevel: Float = 0.0
    @Published private(set) var isMicActive: Bool = false
    @Published private(set) var micPermissionDenied: Bool = false
    @Published private(set) var playingChannel: String? = nil

    private var audioEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var micRecorder: AVAudioRecorder?
    private var meterTimer: Timer?

    func playStereoTone(pan: Float, label: String) {
        stopTone()
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)

            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            engine.attach(player)

            let sampleRate: Double = 44100.0
            let duration: Double = 1.5
            let frameCount = AVAudioFrameCount(sampleRate * duration)
            guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2),
                  let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
                return
            }
            buffer.frameLength = frameCount

            let freq: Double = pan < 0 ? 520.0 : 680.0
            if let leftChannel = buffer.floatChannelData?[0],
               let rightChannel = buffer.floatChannelData?[1] {
                for frame in 0..<Int(frameCount) {
                    let t = Double(frame) / sampleRate
                    let envelope = min(1.0, min(t * 20.0, (duration - t) * 20.0))
                    let sample = Float(sin(2.0 * .pi * freq * t) * 0.35 * envelope)
                    leftChannel[frame] = pan <= 0 ? sample : 0.0
                    rightChannel[frame] = pan >= 0 ? sample : 0.0
                }
            }

            engine.connect(player, to: engine.mainMixerNode, format: format)
            try engine.start()

            self.audioEngine = engine
            self.playerNode = player
            self.playingChannel = label

            player.scheduleBuffer(buffer, at: nil, options: []) { [weak self] in
                Task { @MainActor in
                    if self?.playingChannel == label {
                        self?.playingChannel = nil
                    }
                }
            }
            player.play()
        } catch {
            playingChannel = nil
        }
    }

    func stopTone() {
        playerNode?.stop()
        audioEngine?.stop()
        audioEngine = nil
        playerNode = nil
        playingChannel = nil
    }

    func startMicMeter() {
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self else { return }
                guard granted else {
                    self.micPermissionDenied = true
                    self.isMicActive = false
                    return
                }
                self.micPermissionDenied = false
                self.beginMicSession()
            }
        }
    }

    private func beginMicSession() {
        stopMicMeter()
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
            try session.setActive(true)

            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("netpulse_mic_meter.caf")
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatAppleIMA4),
                AVSampleRateKey: 44100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.min.rawValue
            ]

            let recorder = try AVAudioRecorder(url: tempURL, settings: settings)
            recorder.isMeteringEnabled = true
            recorder.record()

            self.micRecorder = recorder
            self.isMicActive = true

            self.meterTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self, let rec = self.micRecorder else { return }
                    rec.updateMeters()
                    let db = rec.averagePower(forChannel: 0) // -160 .. 0 dB
                    let normalized = max(0.0, min(1.0, (db + 55.0) / 55.0))
                    self.micLevel = normalized
                }
            }
        } catch {
            isMicActive = false
        }
    }

    func stopMicMeter() {
        meterTimer?.invalidate()
        meterTimer = nil
        micRecorder?.stop()
        if let url = micRecorder?.url {
            try? FileManager.default.removeItem(at: url)
        }
        micRecorder = nil
        isMicActive = false
        micLevel = 0.0
    }
}

/// Streams real-time Gyroscope attitude and Magnetic North heading using CMMotionManager.
@MainActor
final class GyroCompassController: ObservableObject {
    @Published private(set) var pitchDeg: Double = 0
    @Published private(set) var rollDeg: Double = 0
    @Published private(set) var yawDeg: Double = 0
    @Published private(set) var headingDeg: Double = 0
    @Published private(set) var isActive: Bool = false

    private let motionManager = CMMotionManager()

    func start() {
        guard motionManager.isDeviceMotionAvailable else { return }
        motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
        isActive = true

        motionManager.startDeviceMotionUpdates(
            using: .xMagneticNorthZVertical,
            to: .main
        ) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let radToDeg = 180.0 / .pi
            Task { @MainActor in
                self.pitchDeg = motion.attitude.pitch * radToDeg
                self.rollDeg = motion.attitude.roll * radToDeg
                self.yawDeg = motion.attitude.yaw * radToDeg
                if motion.heading >= 0 {
                    self.headingDeg = motion.heading
                }
            }
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
        isActive = false
    }
}

/// Runs biometric authentication and haptic/vibration triggers.
enum BiometricAndHapticHelper {
    static func biometryLabel(language: AppLanguage) -> String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        default: return language == .arabic ? "المصادقة الحيوية" : "Biometrics"
        }
    }

    static func evaluateBiometrics(reason: String) async -> Result<Bool, Error> {
        let context = LAContext()
        var authError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &authError) else {
            return .failure(authError ?? NSError(domain: "NetPulse.Biometrics", code: -1, userInfo: nil))
        }

        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, error in
                if let error {
                    continuation.resume(returning: .failure(error))
                } else {
                    continuation.resume(returning: .success(success))
                }
            }
        }
    }

    static func triggerLightImpact() {
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.prepare()
        gen.impactOccurred()
    }

    static func triggerHeavyImpact() {
        let gen = UIImpactFeedbackGenerator(style: .heavy)
        gen.prepare()
        gen.impactOccurred()
    }

    static func triggerSystemVibrate() {
        let gen = UINotificationFeedbackGenerator()
        gen.prepare()
        gen.notificationOccurred(.success)
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }
}
