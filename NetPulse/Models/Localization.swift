import SwiftUI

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

/// Centralized bilingual strings for full Arabic (RTL) and English (LTR) support.
struct AppStrings {
    let language: AppLanguage

    private func t(_ ar: String, _ en: String) -> String {
        language == .arabic ? ar : en
    }

    var appName: String { t("نبض الشبكة", "NetPulse") }
    var liveBadge: String { t("مباشر", "LIVE") }
    var pausedBadge: String { t("متوقف", "PAUSED") }

    // Jitter alert
    var highJitterTitle: String {
        t("تحذير: تذبذب مرتفع في الاتصال!", "High Jitter Alert!")
    }
    func highJitterMessage(_ jitter: Double) -> String {
        let formatted = String(format: "%.1f", jitter)
        return t(
            "التذبذب الحالي \(formatted) ms تجاوز 30ms — قد يؤثر على الألعاب والمكالمات.",
            "Current jitter is \(formatted) ms (above 30ms) — may impact gaming & calls."
        )
    }

    // Offline banner
    var offlineBannerTitle: String {
        t("لا يوجد اتصال بالإنترنت", "No Internet Connection")
    }

    // Center Ping Gauge
    var pingTitle: String { t("زمن الاستجابة", "PING LATENCY") }
    var msUnit: String { "ms" }
    var startMonitoring: String { t("تشغيل القياس الحي", "Start Live Monitor") }
    var stopMonitoring: String { t("إيقاف القياس الحي", "Stop Live Monitor") }
    var timeoutText: String { t("مهلة", "Timeout") }
    var readyText: String { t("جاهز", "Ready") }

    func pingQualityLabel(ms: Double?) -> String {
        guard let ms = ms else { return t("في انتظار القياس", "Waiting for ping") }
        switch ms {
        case ..<45: return t("ممتاز • مثالي للألعاب", "Excellent • Gaming Ready")
        case ..<90: return t("جيد جداً • مستقر", "Great • Stable")
        case ..<150: return t("متوسط • مقبول", "Moderate • Fair")
        default: return t("بطيء • تأخير مرتفع", "High Latency • Laggy")
        }
    }

    // 4 Metric Cards
    var stabilityTitle: String { t("الثبات", "Stability") }
    var jitterTitle: String { t("التذبذب", "Jitter") }
    var thermalTitle: String { t("حالة الحرارة", "Thermal") }
    var serverTitle: String { t("السيرفر المختار", "Server") }
    var tapToChange: String { t("اضغط للتبديل", "Tap to switch") }

    var thermalSubNominal: String { t("أداء مثالي", "Peak Performance") }
    var thermalSubFair: String { t("درجة معتدلة", "Balanced") }
    var thermalSubSerious: String { t("سخونة ملحوظة", "Throttling Risk") }
    var thermalSubCritical: String { t("حرارة حرجة!", "Heavy Throttling") }

    // Chart Section
    var chartTitle: String { t("موجة استقرار الاتصال", "Connection Stability Wave") }
    var last30Readings: String { t("آخر 30 قراءة", "Last 30 samples") }
    var minLabel: String { t("الأدنى", "Min") }
    var avgLabel: String { t("المتوسط", "Avg") }
    var scoreLabel: String { t("التقييم", "Score") }
    var instantPingButton: String { t("قياس فوري", "Instant Ping") }
    var measuringNow: String { t("جارٍ القياس...", "Measuring...") }
    var noChartData: String {
        t("اضغط \"قياس فوري\" أو شغّل المراقبة الحية لبدء الرسم", "Tap \"Instant Ping\" or start live monitor to plot data")
    }

    // Server Picker Sheet
    var selectServerTitle: String { t("اختيار السيرفر وبروتوكول القياس", "Select Server & Protocol") }
    var protocolLabel: String { t("بروتوكول القياس", "Ping Protocol") }
    var protocolDescriptionTCP: String {
        t("TCP Handshake: قياس دقيق لزمن الوصول الفعلي بدون حزمة بيانات إضافية.", "TCP Handshake: Pure transport RTT measurement with minimal overhead.")
    }
    var protocolDescriptionHTTP: String {
        t("HTTP HEAD: يقيس زمن الاستجابة الكامل عبر طلب HTTPS حقيقي.", "HTTP HEAD: Measures real HTTPS round-trip response latency.")
    }
    var doneButton: String { t("تم", "Done") }
}
