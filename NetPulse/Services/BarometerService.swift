import Foundation
import CoreMotion
import Combine

/// Streams real barometric pressure (hPa) via CMAltimeter for water-seal pressure testing.
@MainActor
final class BarometerService: ObservableObject {
    @Published private(set) var isRunning = false
    @Published private(set) var isAvailable = CMAltimeter.isRelativeAltitudeAvailable()
    @Published private(set) var currentPressureHPa: Double?
    @Published private(set) var peakDeltaHPa: Double = 0.0
    @Published private(set) var samples: [PressureSample] = []
    @Published private(set) var verdict: SealTestVerdict = .idle

    private let altimeter = CMAltimeter()
    private var baselineHPa: Double?
    private var sampleIndex = 0
    private let maxSamples = 60

    deinit {
        altimeter.stopRelativeAltitudeUpdates()
    }

    func start() {
        guard CMAltimeter.isRelativeAltitudeAvailable() else {
            isAvailable = false
            verdict = .unavailable
            return
        }

        isAvailable = true
        isRunning = true
        baselineHPa = nil
        peakDeltaHPa = 0.0
        samples.removeAll()
        sampleIndex = 0
        verdict = .measuring

        altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, error in
            guard let self, error == nil, let data else { return }
            // CMAltitudeData.pressure is in kPa; 1 kPa = 10 hPa (mbar)
            let hPa = data.pressure.doubleValue * 10.0

            Task { @MainActor in
                if self.baselineHPa == nil {
                    self.baselineHPa = hPa
                }
                let base = self.baselineHPa ?? hPa
                let delta = hPa - base

                self.sampleIndex += 1
                self.currentPressureHPa = hPa
                if delta > self.peakDeltaHPa {
                    self.peakDeltaHPa = delta
                }

                let sample = PressureSample(
                    index: self.sampleIndex,
                    pressureHPa: hPa,
                    deltaHPa: delta
                )
                self.samples.append(sample)
                if self.samples.count > self.maxSamples {
                    self.samples.removeFirst(self.samples.count - self.maxSamples)
                }

                if self.peakDeltaHPa >= 0.15 {
                    self.verdict = .likelyIntact
                }
            }
        }
    }

    func stop() {
        altimeter.stopRelativeAltitudeUpdates()
        isRunning = false
        if verdict == .measuring {
            verdict = peakDeltaHPa >= 0.15 ? .likelyIntact : .weakOrOpened
        }
    }
}
