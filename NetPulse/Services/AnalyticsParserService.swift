import Foundation
import UIKit

/// Reads hardware info and parses Apple Analytics (.ips / .ips.ca.synced / .json) battery metrics.
final class AnalyticsParserService {

    func currentDeviceInfo() -> DeviceHardwareInfo {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let machineId = readMachineIdentifier()
        let friendlyModel = mapModelIdentifier(machineId)
        let iosVer = "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"

        let homeURL = URL(fileURLWithPath: NSHomeDirectory())
        let values = try? homeURL.resourceValues(forKeys: [
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeTotalCapacityKey
        ])
        let freeBytes = Double(values?.volumeAvailableCapacityForImportantUsage ?? 0)
        let totalBytes = Double(values?.volumeTotalCapacity ?? 0)
        let gbDivisor = 1_000_000_000.0
        let freeGB = freeBytes / gbDivisor
        let totalGB = totalBytes / gbDivisor

        let ramGB = Double(ProcessInfo.processInfo.physicalMemory) / (1024.0 * 1024.0 * 1024.0)

        let rawLevel = UIDevice.current.batteryLevel
        let batteryPct = rawLevel >= 0 ? Int((rawLevel * 100.0).rounded()) : 0
        let state = UIDevice.current.batteryState

        let stateAR: String
        let stateEN: String
        let charging: Bool
        switch state {
        case .charging:
            stateAR = "جاري الشحن"; stateEN = "Charging"; charging = true
        case .full:
            stateAR = "مكتمل الشحن"; stateEN = "Full"; charging = true
        case .unplugged:
            stateAR = "غير متصل بالشاحن"; stateEN = "Unplugged"; charging = false
        case .unknown:
            stateAR = "غير معروف"; stateEN = "Unknown"; charging = false
        @unknown default:
            stateAR = "غير معروف"; stateEN = "Unknown"; charging = false
        }

        return DeviceHardwareInfo(
            modelName: friendlyModel,
            machineIdentifier: machineId,
            iosVersion: iosVer,
            freeStorageGB: freeGB,
            totalStorageGB: totalGB,
            totalRamGB: ramGB,
            batteryPercent: batteryPct,
            batteryStateTextAR: stateAR,
            batteryStateTextEN: stateEN,
            isCharging: charging
        )
    }

    func parseAnalyticsFile(at url: URL) throws -> BatteryAnalyticsResult {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let data = try Data(contentsOf: url)
        guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .ascii) else {
            throw NSError(domain: "NetPulse.Analytics", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unable to decode file as UTF-8/ASCII"])
        }

        var cycleCount: Int?
        var nominalCap: Int?
        var designCap: Int?
        var rawMaxCap: Int?
        var maxPct: Int?

        // 1. Try JSON / NDJSON line-by-line traversal first
        let lines = text.components(separatedBy: .newlines)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.hasPrefix("{") || trimmed.hasPrefix("[") else { continue }
            if let lineData = trimmed.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: lineData) {
                extractKeys(
                    from: obj,
                    cycleCount: &cycleCount,
                    nominalCap: &nominalCap,
                    designCap: &designCap,
                    rawMaxCap: &rawMaxCap,
                    maxPct: &maxPct
                )
            }
        }

        // 2. Fallback regex extraction for multi-line JSON / plist / key-value logs
        if cycleCount == nil {
            cycleCount = extractInt(pattern: #"(?:"last_value_CycleCount"|"CycleCount"|CycleCount)\s*[:=]\s*(\d+)"#, in: text)
        }
        if nominalCap == nil {
            nominalCap = extractInt(pattern: #"(?:"last_value_NominalChargeCapacity"|"NominalChargeCapacity"|NominalChargeCapacity)\s*[:=]\s*(\d+)"#, in: text)
        }
        if designCap == nil {
            designCap = extractInt(pattern: #"(?:"last_value_DesignCapacity"|"DesignCapacity"|DesignCapacity)\s*[:=]\s*(\d+)"#, in: text)
        }
        if rawMaxCap == nil {
            rawMaxCap = extractInt(pattern: #"(?:"last_value_AppleRawMaxCapacity"|"AppleRawMaxCapacity"|AppleRawMaxCapacity)\s*[:=]\s*(\d+)"#, in: text)
        }
        if maxPct == nil {
            maxPct = extractInt(pattern: #"(?:"last_value_MaximumCapacityPercent"|"MaximumCapacityPercent"|MaximumCapacityPercent)\s*[:=]\s*(\d+)"#, in: text)
        }

        return BatteryAnalyticsResult(
            fileName: url.lastPathComponent,
            cycleCount: cycleCount,
            nominalChargeCapacity: nominalCap,
            designCapacity: designCap,
            appleRawMaxCapacity: rawMaxCap,
            reportedMaxPercent: maxPct
        )
    }

    private func extractKeys(
        from any: Any,
        cycleCount: inout Int?,
        nominalCap: inout Int?,
        designCap: inout Int?,
        rawMaxCap: inout Int?,
        maxPct: inout Int?
    ) {
        if let dict = any as? [String: Any] {
            for (key, value) in dict {
                if let intVal = intFromAny(value) {
                    switch key {
                    case "last_value_CycleCount", "CycleCount":
                        cycleCount = cycleCount ?? intVal
                    case "last_value_NominalChargeCapacity", "NominalChargeCapacity":
                        nominalCap = nominalCap ?? intVal
                    case "last_value_DesignCapacity", "DesignCapacity":
                        designCap = designCap ?? intVal
                    case "last_value_AppleRawMaxCapacity", "AppleRawMaxCapacity":
                        rawMaxCap = rawMaxCap ?? intVal
                    case "last_value_MaximumCapacityPercent", "MaximumCapacityPercent":
                        maxPct = maxPct ?? intVal
                    default:
                        break
                    }
                } else {
                    extractKeys(
                        from: value,
                        cycleCount: &cycleCount,
                        nominalCap: &nominalCap,
                        designCap: &designCap,
                        rawMaxCap: &rawMaxCap,
                        maxPct: &maxPct
                    )
                }
            }
        } else if let array = any as? [Any] {
            for item in array {
                extractKeys(
                    from: item,
                    cycleCount: &cycleCount,
                    nominalCap: &nominalCap,
                    designCap: &designCap,
                    rawMaxCap: &rawMaxCap,
                    maxPct: &maxPct
                )
            }
        }
    }

    private func intFromAny(_ value: Any) -> Int? {
        if let num = value as? Int { return num }
        if let num = value as? Double { return Int(num) }
        if let str = value as? String { return Int(str) }
        return nil
    }

    private func extractInt(pattern: String, in text: String) -> Int? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, options: [], range: range)
        // Prefer the last occurrence if multiple snapshots exist in the log
        guard let match = matches.last, match.numberOfRanges > 1,
              let valRange = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return Int(text[valRange])
    }

    private func readMachineIdentifier() -> String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        return mirror.children.reduce(into: "") { result, element in
            guard let value = element.value as? Int8, value != 0 else { return }
            result.append(Character(UnicodeScalar(UInt8(value))))
        }
    }

    private func mapModelIdentifier(_ id: String) -> String {
        let map: [String: String] = [
            "iPhone14,2": "iPhone 13 Pro",
            "iPhone14,3": "iPhone 13 Pro Max",
            "iPhone14,4": "iPhone 13 mini",
            "iPhone14,5": "iPhone 13",
            "iPhone14,6": "iPhone SE (3rd gen)",
            "iPhone14,7": "iPhone 14",
            "iPhone14,8": "iPhone 14 Plus",
            "iPhone15,2": "iPhone 14 Pro",
            "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro",
            "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone17,1": "iPhone 16 Pro",
            "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,3": "iPhone 16",
            "iPhone17,4": "iPhone 16 Plus",
            "iPhone17,5": "iPhone 16e",
            "iPhone13,1": "iPhone 12 mini",
            "iPhone13,2": "iPhone 12",
            "iPhone13,3": "iPhone 12 Pro",
            "iPhone13,4": "iPhone 12 Pro Max",
            "iPhone12,1": "iPhone 11",
            "iPhone12,3": "iPhone 11 Pro",
            "iPhone12,5": "iPhone 11 Pro Max",
            "iPhone11,2": "iPhone XS",
            "iPhone11,6": "iPhone XS Max",
            "iPhone11,8": "iPhone XR"
        ]
        return map[id] ?? id
    }
}
