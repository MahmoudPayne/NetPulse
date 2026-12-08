import SwiftUI
import Combine

enum AppLanguage: String, CaseIterable, Codable {
    case arabic = "ar"
    case english = "en"

    var next: AppLanguage {
        self == .arabic ? .english : .arabic
    }

    var toggleLabel: String {
        self == .arabic ? "EN" : "AR"
    }

    var layoutDirection: LayoutDirection {
        self == .arabic ? .rightToLeft : .leftToRight
    }
}

/// Shared application settings synchronized across all 4 tabs.
@MainActor
final class AppSettings: ObservableObject {
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.languageKey)
        }
    }

    private static let languageKey = "netpulse.language"

    init() {
        if let saved = UserDefaults.standard.string(forKey: Self.languageKey),
           let lang = AppLanguage(rawValue: saved) {
            self.language = lang
        } else {
            self.language = .arabic
        }
    }

    var strings: AppStrings {
        AppStrings(language: language)
    }

    func t(_ ar: String, _ en: String) -> String {
        language == .arabic ? ar : en
    }

    func toggleLanguage() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            language = language.next
        }
    }
}
