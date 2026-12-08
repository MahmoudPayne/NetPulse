import SwiftUI

/// Centralized bilingual strings for full Arabic (RTL) and English (LTR) support across all 4 tabs.
struct AppStrings {
    let language: AppLanguage

    func t(_ ar: String, _ en: String) -> String {
        language == .arabic ? ar : en
    }

    // MARK: - Tabs
    var tabPulse: String { t("النبض", "Pulse") }
    var tabWifiPro: String { t("الشبكة", "Wi-Fi Pro") }
    var tabBatterySeal: String { t("البطارية", "Battery & Seal") }
    var tabDiagnostics: String { t("فحص الجهاز", "Diagnostics") }

    // MARK: - Tab 1 (Pulse)
    var appName: String { t("نبض الشبكة", "NetPulse") }
    var liveBadge: String { t("مباشر", "LIVE") }
    var pausedBadge: String { t("متوقف", "PAUSED") }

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
    var offlineBannerTitle: String {
        t("لا يوجد اتصال بالإنترنت", "No Internet Connection")
    }

    var pingTitle: String { t("زمن الاستجابة", "PING LATENCY") }
    var msUnit: String { "ms" }
    var startMonitoring: String { t("تشغيل القياس الحي", "Start Live Monitor") }
    var stopMonitoring: String { t("إيقاف القياس الحي", "Stop Live Monitor") }
    var timeoutText: String { t("مهلة", "Timeout") }

    func pingQualityLabel(ms: Double?) -> String {
        guard let ms = ms else { return t("في انتظار القياس", "Waiting for ping") }
        switch ms {
        case ..<45: return t("ممتاز • مثالي للألعاب", "Excellent • Gaming Ready")
        case ..<90: return t("جيد جداً • مستقر", "Great • Stable")
        case ..<150: return t("متوسط • مقبول", "Moderate • Fair")
        default: return t("بطيء • تأخير مرتفع", "High Latency • Laggy")
        }
    }

    var stabilityTitle: String { t("الثبات", "Stability") }
    var jitterTitle: String { t("التذبذب", "Jitter") }
    var thermalTitle: String { t("حالة الحرارة", "Thermal") }
    var serverTitle: String { t("السيرفر المختار", "Server") }
    var tapToChange: String { t("اضغط للتبديل", "Tap to switch") }

    var thermalSubNominal: String { t("أداء مثالي", "Peak Performance") }
    var thermalSubFair: String { t("درجة معتدلة", "Balanced") }
    var thermalSubSerious: String { t("سخونة ملحوظة", "Throttling Risk") }
    var thermalSubCritical: String { t("حرارة حرجة!", "Heavy Throttling") }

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

    var selectServerTitle: String { t("اختيار السيرفر وبروتوكول القياس", "Select Server & Protocol") }
    var protocolLabel: String { t("بروتوكول القياس", "Ping Protocol") }
    var protocolDescriptionTCP: String {
        t("TCP Handshake: قياس دقيق لزمن الوصول الفعلي بدون حزمة بيانات إضافية.", "TCP Handshake: Pure transport RTT measurement with minimal overhead.")
    }
    var protocolDescriptionHTTP: String {
        t("HTTP HEAD: يقيس زمن الاستجابة الكامل عبر طلب HTTPS حقيقي.", "HTTP HEAD: Measures real HTTPS round-trip response latency.")
    }
    var doneButton: String { t("تم", "Done") }

    // MARK: - Tab 2 (Wi-Fi Pro)
    var wifiProTitle: String { t("الشبكة والسرعة", "Wi-Fi Pro") }
    var speedTestTitle: String { t("اختبار السرعة الحقيقي", "Live Speed Test") }
    var startSpeedTest: String { t("بدء اختبار السرعة", "Start Speed Test") }
    var stopSpeedTest: String { t("إيقاف الاختبار", "Stop Test") }
    var testingDownload: String { t("جارٍ قياس التحميل...", "Testing Download...") }
    var testingUpload: String { t("جارٍ قياس الرفع...", "Testing Upload...") }
    var speedReady: String { t("جاهز للقياس", "Ready to test") }
    var speedDone: String { t("اكتمل القياس", "Test Completed") }
    var downloadLabel: String { t("التحميل", "Download") }
    var uploadLabel: String { t("الرفع", "Upload") }
    var mbpsUnit: String { "Mbps" }

    var networkDetailsTitle: String { t("تفاصيل الشبكة الحالية", "Network Details") }
    var refreshInfo: String { t("تحديث", "Refresh") }
    var ispLabel: String { t("شركة الإنترنت (ISP)", "ISP") }
    var publicIPLabel: String { t("الـ Public IP", "Public IP") }
    var cityLabel: String { t("المدينة / الموقع", "City / Location") }
    var localIPLabel: String { t("الـ Local IP للجهاز", "Device Local IP") }
    var gatewayLabel: String { t("عنوان الراوتر (Gateway)", "Router Gateway") }
    var signalProximityLabel: String { t("جودة وقرب الإشارة التقديرية", "Estimated Signal Proximity") }

    func proximityTitle(_ level: SignalProximityLevel) -> String {
        switch level {
        case .unknown: return t("غير مقاس", "Not measured")
        case .excellent: return t("ممتاز • قريب جداً من الراوتر", "Excellent • Very Close")
        case .good: return t("جيد جداً • تغطية مستقرة", "Good • Strong Signal")
        case .fair: return t("متوسط • مسافة متوسطة", "Fair • Moderate Distance")
        case .weak: return t("ضعيف • بعيد أو يوجد تداخل", "Weak • Far / Interference")
        }
    }

    var lanScannerTitle: String { t("الأجهزة المتصلة على الشبكة", "Connected LAN Devices") }
    var scanLanButton: String { t("مسح الشبكة", "Scan LAN") }
    var scanningLan: String { t("جارٍ الفحص...", "Scanning...") }
    var lanEmptyHint: String {
        t("اضغط \"مسح الشبكة\" لاكتشاف الأجهزة عبر TCP و Bonjour", "Tap \"Scan LAN\" to discover devices via TCP & Bonjour")
    }
    var thisDeviceTag: String { t("جهازك", "This iPhone") }
    var routerTag: String { t("الراوتر", "Router") }

    var routerAdminTitle: String { t("صفحة إعدادات الراوتر", "Router Admin Panel") }
    var customRouterPlaceholder: String { t("أو اكتب عنوان الراوتر (مثل 192.168.1.1)", "Custom router IP (e.g. 192.168.1.1)") }
    var openInAppBrowser: String { t("فتح هنا", "Open Here") }
    var openInSafari: String { t("فتح في Safari", "Safari") }

    var dohGeneratorTitle: String { t("مولّد DNS مشفّر (DoH)", "Encrypted DNS (DoH) Generator") }
    var dohGeneratorSubtitle: String {
        t("إنشاء ملف .mobileconfig لتشفير الـ DNS وحماية الاتصال على مستوى النظام.", "Generate a .mobileconfig profile for system-wide encrypted DNS.")
    }
    var exportMobileConfigButton: String {
        t("توليد وتصدير ملف .mobileconfig", "Generate & Export .mobileconfig")
    }
    var dohInstallStepsTitle: String { t("خطوات التثبيت على الآيفون:", "How to install on iPhone:") }
    var dohInstallStepsBody: String {
        t(
            "احفظ الملف في «الملفات» ثم افتحه (أو افتح الإعدادات ← عام ← VPN وإدارة الجهاز ← اختر ملف تعريف NetPulse ← تثبيت).",
            "Save to Files & tap it, then open Settings → General → VPN & Device Management → NetPulse Profile → Install."
        )
    }

    // MARK: - Tab 3 (Battery & Seal)
    var batterySealTitle: String { t("البطارية وكشف الفتح", "Battery & Seal") }
    var deviceInfoTitle: String { t("معلومات الجهاز السريعة", "Device Specs") }
    var modelLabel: String { t("الموديل", "Model") }
    var iosVersionLabel: String { t("إصدار النظام", "iOS Version") }
    var storageLabel: String { t("المساحة (متاح / الكل)", "Storage (Free / Total)") }
    var ramLabel: String { t("الذاكرة (RAM)", "Memory (RAM)") }
    var batteryLabel: String { t("البطارية والشحن", "Battery & Charging") }

    var analyticsTitle: String { t("قارئ تحليلات البطارية (Apple Analytics)", "Apple Analytics Battery Reader") }
    var importAnalyticsButton: String { t("استيراد ملف Analytics (.ips / .json)", "Import Analytics File (.ips / .json)") }
    var cycleCountLabel: String { t("دورات الشحن", "Cycle Count") }
    var actualCapacityLabel: String { t("السعة الفعلية", "Nominal Capacity") }
    var designCapacityLabel: String { t("السعة التصميمية", "Design Capacity") }
    var realHealthLabel: String { t("الصحة الحقيقية", "Real Health") }
    var analyticsStepsTitle: String { t("كيف تحصل على الملف من الآيفون؟", "How to find the file on iPhone:") }
    var analyticsStepsBody: String {
        t(
            "الإعدادات ← الخصوصية والأمان ← التحليلات والتحسينات ← بيانات التحليلات ← اختر أحدث ملف يبدأ بـ Analytics-202... ← مشاركة ← حفظ في الملفات، ثم استورده هنا.",
            "Settings → Privacy & Security → Analytics & Improvements → Analytics Data → Pick latest Analytics-202... file → Share → Save to Files, then import it here."
        )
    }

    var barometerTitle: String { t("اختبار عزل المياه وكشف الفتح (البارومتر)", "Barometer Water-Seal Test") }
    var barometerSubtitle: String {
        t("اضغط بإصبعك ضغطة خفيفة متواصلة على منتصف الشاشة أثناء الاختبار؛ الهاتف السليم يرتفع فيه الضغط الداخلي لحظياً ثم يثبت.", "Gently press the center of the screen during the test; an intact seal shows a temporary pressure rise.")
    }
    var startSealTest: String { t("بدء اختبار الضغط", "Start Seal Test") }
    var stopSealTest: String { t("إيقاف الاختبار", "Stop Test") }
    var currentPressureLabel: String { t("الضغط الحالي", "Pressure") }
    var peakDeltaLabel: String { t("أعلى ارتفاع (Δ)", "Peak Spike (Δ)") }

    func sealVerdictText(_ verdict: SealTestVerdict) -> String {
        switch verdict {
        case .idle: return t("اضغط ابدأ ثم اضغط بخفة على الشاشة", "Tap Start, then press screen lightly")
        case .measuring: return t("جارٍ القياس — اضغط الآن برفق على الشاشة...", "Measuring — gently press screen now...")
        case .likelyIntact: return t("استجابة ضغط واضحة (+0.15 hPa فأكثر) — مؤشر جيد لسلامة العزل", "Clear pressure spike (+0.15 hPa+) — Seal responds well")
        case .weakOrOpened: return t("تغيّر الضغط ضعيف — قد يكون الجهاز مفتوحاً أو العزل غير محكم", "Minimal pressure change — Seal may be weak or opened")
        case .unavailable: return t("حساس البارومتر غير متاح على هذا الجهاز", "Barometer sensor unavailable on this device")
        }
    }

    var checklistTitle: String { t("قائمة فحص قبل الشراء (كشف التلاعب)", "Pre-Purchase Inspection Checklist") }

    // MARK: - Tab 4 (Diagnostics)
    var diagnosticsTitle: String { t("فحص الهاردوير الشامل", "Hardware Diagnostics") }
    var passedLabel: String { t("ناجح", "Passed") }
    var failedLabel: String { t("فاشل", "Failed") }
    var pendingLabel: String { t("لم يُفحص", "Pending") }
    var resetTestsButton: String { t("إعادة تعيين الكل", "Reset All") }
    var markPass: String { t("يعمل بنجاح", "Mark Pass") }
    var markFail: String { t("يوجد عطل", "Mark Fail") }

    func testTitle(_ id: DiagnosticTestID) -> String {
        switch id {
        case .deadPixels: return t("فحص البكسلات الميتة", "Dead Pixel Screen Test")
        case .touchGrid: return t("شبكة اختبار اللمس", "Multi-Touch Grid Test")
        case .cameraFlash: return t("الكاميرا الأمامية والخلفية والفلاش", "Back/Front Camera & Flash")
        case .audioMic: return t("السماعات (يمين/شمال) والمايكروفون", "Stereo Speakers & Mic")
        case .biometrics: return t("اختبار Face ID / Touch ID", "Face ID / Touch ID")
        case .haptics: return t("الاهتزاز (Taptic / Vibration)", "Haptics & Vibration")
        case .gyroCompass: return t("الجيروسكوب والبوصلة", "Gyroscope & Compass")
        }
    }

    func testSubtitle(_ id: DiagnosticTestID) -> String {
        switch id {
        case .deadPixels: return t("ألوان شاشة كاملة لكشف النقاط العالقة", "Full-screen RGB/BW colors check")
        case .touchGrid: return t("امسح عبر كل المربعات للتأكد من استجابة اللمس", "Swipe across all grid cells")
        case .cameraFlash: return t("معاينة حية للكاميرا وتبديل العدسات والفلاش", "Live camera preview & torch toggle")
        case .audioMic: return t("نغمة ستيريو يمين/يسار ومؤشر صوت المايك الحي", "Left/Right tone + live mic level")
        case .biometrics: return t("تحقق فعلي من حساس البصمة أو الوجه", "Verify biometric hardware prompt")
        case .haptics: return t("نبضات الاهتزاز الخفيفة والقوية", "Test Taptic Engine & vibration")
        case .gyroCompass: return t("ميل الجهاز وزاوية الاتجاه المغناطيسي مباشرة", "Live Pitch/Roll/Yaw & heading")
        }
    }
}
