import Foundation

struct DeviceHardwareInfo: Equatable {
    let modelName: String
    let machineIdentifier: String
    let iosVersion: String
    let freeStorageGB: Double
    let totalStorageGB: Double
    let totalRamGB: Double
    let batteryPercent: Int
    let batteryStateTextAR: String
    let batteryStateTextEN: String
    let isCharging: Bool
}

struct BatteryAnalyticsResult: Equatable {
    let fileName: String
    let cycleCount: Int?
    let nominalChargeCapacity: Int?
    let designCapacity: Int?
    let appleRawMaxCapacity: Int?
    let reportedMaxPercent: Int?

    var effectiveCurrentCapacity: Int? {
        nominalChargeCapacity ?? appleRawMaxCapacity
    }

    var calculatedHealthPercent: Double? {
        if let current = effectiveCurrentCapacity, let design = designCapacity, design > 0 {
            return min(110.0, (Double(current) / Double(design)) * 100.0)
        }
        if let reported = reportedMaxPercent {
            return Double(reported)
        }
        return nil
    }
}

struct PressureSample: Identifiable, Equatable {
    let id = UUID()
    let index: Int
    let pressureHPa: Double
    let deltaHPa: Double
}

enum SealTestVerdict: Equatable {
    case idle
    case measuring
    case likelyIntact
    case weakOrOpened
    case unavailable
}

struct PrePurchaseCheckItem: Identifiable, Equatable {
    let id: String
    let titleAR: String
    let titleEN: String
    let detailAR: String
    let detailEN: String
    var isChecked: Bool = false
}
