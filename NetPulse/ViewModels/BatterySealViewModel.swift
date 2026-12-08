import Foundation
import UIKit
import Combine

@MainActor
final class BatterySealViewModel: ObservableObject {
    @Published private(set) var deviceInfo: DeviceHardwareInfo
    @Published private(set) var thermalLevel: DeviceThermalLevel = .cool

    // Analytics reader
    @Published private(set) var analyticsResult: BatteryAnalyticsResult?
    @Published private(set) var analyticsError: String?
    @Published var showFileImporter: Bool = false

    // Barometer water-seal test
    let barometer = BarometerService()

    // Pre-purchase checklist
    @Published var checklist: [PrePurchaseCheckItem] = [
        PrePurchaseCheckItem(
            id: "parts",
            titleAR: "سجل القطع والخدمة (Parts & Service History)",
            titleEN: "Parts & Service History",
            detailAR: "افتح الإعدادات ← عام ← حول. تأكد من عدم ظهور رسالة قطعة غير معروفة (Unknown Part) للشاشة أو البطارية أو الكاميرا.",
            detailEN: "Open Settings → General → About. Verify no 'Unknown Part' warning appears for Display, Battery, or Camera."
        ),
        PrePurchaseCheckItem(
            id: "truetone",
            titleAR: "ميزة True Tone و Face ID",
            titleEN: "True Tone & Face ID Check",
            detailAR: "اسحب مركز التحكم واضغط مطولاً على شريط السطوع؛ يجب أن يظهر زر True Tone إذا كانت الشاشة أصلية أو مبرمجة بشكل سليم.",
            detailEN: "Long-press Brightness in Control Center; True Tone toggle should appear and respond cleanly."
        ),
        PrePurchaseCheckItem(
            id: "diagnostics",
            titleAR: "فحص Apple Diagnostics والهيكل",
            titleEN: "Apple Diagnostics & Frame Inspection",
            detailAR: "تحقق من تطابق رقم الـ IMEI/Serial على الشاشة مع درج الشريحة، وتأكد من عدم وجود فراغ أو لاصق حول حواف الشاشة ومسامير القاع.",
            detailEN: "Verify serial/IMEI matches SIM tray, inspect bottom pentalobe screws and screen bezel flushness."
        )
    ]

    private let parser = AnalyticsParserService()
    private let thermalMonitor = ThermalMonitorService()
    private var cancellables = Set<AnyCancellable>()

    init() {
        self.deviceInfo = parser.currentDeviceInfo()

        thermalMonitor.$thermalLevel
            .receive(on: RunLoop.main)
            .assign(to: &$thermalLevel)

        NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)
            .merge(with: NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification))
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshDeviceInfo()
            }
            .store(in: &cancellables)

        barometer.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }

    func refreshDeviceInfo() {
        deviceInfo = parser.currentDeviceInfo()
        thermalMonitor.refresh()
    }

    func handleImportedFile(_ result: Result<[URL], Error>) {
        analyticsError = nil
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                let parsed = try parser.parseAnalyticsFile(at: url)
                if parsed.cycleCount == nil && parsed.effectiveCurrentCapacity == nil && parsed.designCapacity == nil {
                    analyticsResult = parsed
                    analyticsError = "لم يتم العثور على حقول البطارية داخل هذا الملف. تأكد من اختيار ملف Analytics-202...ips.ca.synced / No battery metrics found in this file."
                } else {
                    analyticsResult = parsed
                }
            } catch {
                analyticsError = error.localizedDescription
            }
        case .failure(let error):
            analyticsError = error.localizedDescription
        }
    }

    func toggleChecklistItem(_ id: String) {
        if let idx = checklist.firstIndex(where: { $0.id == id }) {
            checklist[idx].isChecked.toggle()
        }
    }
}
