import Foundation
import SwiftUI

@MainActor
final class DiagnosticsViewModel: ObservableObject {
    @Published private(set) var statuses: [DiagnosticTestID: DiagnosticStatus] = [:]
    @Published var activeTest: DiagnosticTestID?
    @Published var biometricMessage: String?

    init() {
        resetAll()
    }

    func status(for id: DiagnosticTestID) -> DiagnosticStatus {
        statuses[id] ?? .pending
    }

    func setStatus(_ status: DiagnosticStatus, for id: DiagnosticTestID) {
        statuses[id] = status
    }

    func resetAll() {
        for test in DiagnosticTestID.allCases {
            statuses[test] = .pending
        }
        biometricMessage = nil
    }

    var passedCount: Int {
        statuses.values.filter { $0 == .passed }.count
    }

    var failedCount: Int {
        statuses.values.filter { $0 == .failed }.count
    }

    var totalCount: Int {
        DiagnosticTestID.allCases.count
    }

    func runBiometricTest(language: AppLanguage) {
        let reason = language == .arabic
        ? "تأكيد عمل مستشعر Face ID / Touch ID بنجاح"
        : "Verify Face ID / Touch ID sensor functionality"

        Task {
            let result = await BiometricAndHapticHelper.evaluateBiometrics(reason: reason)
            switch result {
            case .success(let ok):
                self.setStatus(ok ? .passed : .failed, for: .biometrics)
                self.biometricMessage = ok
                ? (language == .arabic ? "تم التحقق من البصمة/الوجه بنجاح" : "Biometric verification succeeded")
                : (language == .arabic ? "فشل التحقق" : "Verification failed")
            case .failure(let error):
                self.setStatus(.failed, for: .biometrics)
                self.biometricMessage = error.localizedDescription
            }
        }
    }
}
