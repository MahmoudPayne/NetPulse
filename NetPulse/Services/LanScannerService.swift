import Foundation
import Network
import Darwin

private final class LanProbeGuard {
    private let lock = NSLock()
    private var completed = false
    private let continuation: CheckedContinuation<Double?, Never>

    init(_ continuation: CheckedContinuation<Double?, Never>) {
        self.continuation = continuation
    }

    func finish(_ value: Double?) {
        lock.lock()
        guard !completed else {
            lock.unlock()
            return
        }
        completed = true
        lock.unlock()
        continuation.resume(returning: value)
    }
}

/// Discovers local interface IP, probable router gateway, gateway ping quality, and LAN devices via TCP + Bonjour.
final class LanScannerService {
    private let probeQueue = DispatchQueue(label: "com.netpulse.lanscan", qos: .utility)

    /// Reads the active local IPv4 address & netmask using BSD getifaddrs().
    func getLocalInterfaceInfo() -> LocalNetworkInterfaceInfo {
        var ifaddrPtr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddrPtr) == 0, let firstAddr = ifaddrPtr else {
            return LocalNetworkInterfaceInfo(localIP: nil, subnetMask: nil, interfaceName: nil)
        }
        defer { freeifaddrs(ifaddrPtr) }

        var wifiResult: LocalNetworkInterfaceInfo?
        var fallbackResult: LocalNetworkInterfaceInfo?

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let interface = current.pointee
            let flags = Int32(interface.ifa_flags)
            let isUp = (flags & (IFF_UP | IFF_RUNNING)) == (IFF_UP | IFF_RUNNING)
            let isLoopback = (flags & IFF_LOOPBACK) != 0

            if isUp && !isLoopback, let addr = interface.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) {
                let name = String(cString: interface.ifa_name)
                var hostBuffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                getnameinfo(
                    addr,
                    socklen_t(addr.pointee.sa_len),
                    &hostBuffer,
                    socklen_t(hostBuffer.count),
                    nil,
                    0,
                    NI_NUMERICHOST
                )
                let ipString = String(cString: hostBuffer)

                var maskString: String?
                if let netmask = interface.ifa_netmask {
                    var maskBuffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    getnameinfo(
                        netmask,
                        socklen_t(netmask.pointee.sa_len),
                        &maskBuffer,
                        socklen_t(maskBuffer.count),
                        nil,
                        0,
                        NI_NUMERICHOST
                    )
                    maskString = String(cString: maskBuffer)
                }

                let info = LocalNetworkInterfaceInfo(localIP: ipString, subnetMask: maskString, interfaceName: name)
                if name == "en0" {
                    wifiResult = info
                    break
                } else if fallbackResult == nil {
                    fallbackResult = info
                }
            }
            ptr = interface.ifa_next
        }

        return wifiResult ?? fallbackResult ?? LocalNetworkInterfaceInfo(localIP: nil, subnetMask: nil, interfaceName: nil)
    }

    /// Probes common gateway suffixes on the local /24 subnet to identify the router IP and measure internal latency.
    func detectGatewayAndPing(localIP: String?) async -> (gatewayIP: String?, pingMs: Double?) {
        guard let localIP, let prefix = subnetPrefix(from: localIP) else {
            return (nil, nil)
        }

        let candidates = ["\(prefix).1", "\(prefix).254", "\(prefix).250", "\(prefix).2", "\(prefix).100"]
        for candidate in candidates {
            if let rtt = await probeAnyPort(ip: candidate, ports: [80, 443, 53], timeout: 0.35) {
                // Take 2 more quick samples to smooth router ping
                var samples: [Double] = [rtt]
                for _ in 0..<2 {
                    if let nextRtt = await probeAnyPort(ip: candidate, ports: [80, 443, 53], timeout: 0.35) {
                        samples.append(nextRtt)
                    }
                }
                let avg = samples.reduce(0, +) / Double(samples.count)
                return (candidate, avg)
            }
        }
        return ("\(prefix).1", nil)
    }

    /// Scans local /24 subnet via concurrent TCP probes and Bonjour (NWBrowser) discovery.
    func scanLAN(localIP: String?, gatewayIP: String?) async -> [LANDevice] {
        var deviceMap: [String: LANDevice] = [:]

        if let localIP {
            deviceMap[localIP] = LANDevice(
                ipAddress: localIP,
                name: "iPhone",
                serviceTag: "LOCAL",
                latencyMs: 0.1,
                isCurrentDevice: true,
                isGateway: false
            )
        }

        // Start Bonjour browsing across common LAN service types in parallel
        async let bonjourNamesTask = discoverBonjourServiceNames(durationSeconds: 1.8)

        if let localIP, let prefix = subnetPrefix(from: localIP) {
            let ips = (1...254).map { "\(prefix).\($0)" }.filter { $0 != localIP }
            let batchSize = 32
            for start in stride(from: 0, to: ips.count, by: batchSize) {
                let end = min(start + batchSize, ips.count)
                let slice = Array(ips[start..<end])
                await withTaskGroup(of: LANDevice?.self) { group in
                    for ip in slice {
                        group.addTask {
                            if let (port, rtt) = await self.probeDevice(ip: ip, ports: [80, 443, 22, 445, 62078, 53], timeout: 0.28) {
                                let hostName = self.reverseDNS(ip: ip)
                                let isGw = (ip == gatewayIP)
                                let label = isGw ? "Router / Gateway" : (hostName ?? "LAN Device")
                                return LANDevice(
                                    ipAddress: ip,
                                    name: label,
                                    serviceTag: "TCP:\(port)",
                                    latencyMs: rtt,
                                    isCurrentDevice: false,
                                    isGateway: isGw
                                )
                            }
                            return nil
                        }
                    }
                    for await found in group {
                        if let dev = found {
                            deviceMap[dev.ipAddress] = dev
                        }
                    }
                }
            }
        }

        let bonjourDevices = await bonjourNamesTask
        for bDev in bonjourDevices {
            // Merge Bonjour friendly names where possible or append unique mDNS entries
            if let existingKey = deviceMap.keys.first(where: { key in
                deviceMap[key]?.name.localizedCaseInsensitiveContains(bDev.name) == true
            }) {
                deviceMap[existingKey]?.serviceTag += " • \(bDev.serviceTag)"
            } else if !bDev.ipAddress.isEmpty, var existing = deviceMap[bDev.ipAddress] {
                existing.name = bDev.name
                existing.serviceTag = "\(existing.serviceTag) • \(bDev.serviceTag)"
                deviceMap[bDev.ipAddress] = existing
            } else {
                deviceMap[bDev.id] = bDev
            }
        }

        return deviceMap.values.sorted { lhs, rhs in
            if lhs.isGateway != rhs.isGateway { return lhs.isGateway }
            if lhs.isCurrentDevice != rhs.isCurrentDevice { return lhs.isCurrentDevice }
            return lhs.ipAddress.compare(rhs.ipAddress, options: .numeric) == .orderedAscending
        }
    }

    private func subnetPrefix(from ip: String) -> String? {
        let parts = ip.split(separator: ".")
        guard parts.count == 4 else { return nil }
        return "\(parts[0]).\(parts[1]).\(parts[2])"
    }

    private func probeAnyPort(ip: String, ports: [UInt16], timeout: TimeInterval) async -> Double? {
        for port in ports {
            if let rtt = await probeTCP(ip: ip, port: port, timeout: timeout) {
                return rtt
            }
        }
        return nil
    }

    private func probeDevice(ip: String, ports: [UInt16], timeout: TimeInterval) async -> (UInt16, Double)? {
        for port in ports {
            if let rtt = await probeTCP(ip: ip, port: port, timeout: timeout) {
                return (port, rtt)
            }
        }
        return nil
    }

    private func probeTCP(ip: String, port: UInt16, timeout: TimeInterval) async -> Double? {
        guard let nwPort = NWEndpoint.Port(rawValue: port) else { return nil }
        return await withCheckedContinuation { continuation in
            let guardBox = LanProbeGuard(continuation)
            let connection = NWConnection(host: NWEndpoint.Host(ip), port: nwPort, using: .tcp)
            let startNs = DispatchTime.now().uptimeNanoseconds

            let timeoutWork = DispatchWorkItem {
                connection.cancel()
                guardBox.finish(nil)
            }
            probeQueue.asyncAfter(deadline: .now() + timeout, execute: timeoutWork)

            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    let ms = Double(DispatchTime.now().uptimeNanoseconds - startNs) / 1_000_000.0
                    timeoutWork.cancel()
                    connection.cancel()
                    guardBox.finish(ms)
                case .failed(_), .cancelled:
                    timeoutWork.cancel()
                    connection.cancel()
                    guardBox.finish(nil)
                default:
                    break
                }
            }

            connection.start(queue: probeQueue)
        }
    }

    private func reverseDNS(ip: String) -> String? {
        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        guard inet_pton(AF_INET, ip, &addr.sin_addr) == 1 else { return nil }

        var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        let res = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockPtr in
                getnameinfo(sockPtr, socklen_t(MemoryLayout<sockaddr_in>.size), &host, socklen_t(host.count), nil, 0, NI_NAMEREQD)
            }
        }
        guard res == 0 else { return nil }
        let name = String(cString: host)
        return name == ip ? nil : name
    }

    private func discoverBonjourServiceNames(durationSeconds: TimeInterval) async -> [LANDevice] {
        let types: [(type: String, label: String)] = [
            ("_airplay._tcp", "AirPlay"),
            ("_companion-link._tcp", "Apple"),
            ("_http._tcp", "HTTP"),
            ("_ipp._tcp", "Printer"),
            ("_smb._tcp", "SMB"),
            ("_ssh._tcp", "SSH")
        ]

        var collected: [String: LANDevice] = [:]
        let lock = NSLock()
        var browsers: [NWBrowser] = []

        for entry in types {
            let descriptor = NWBrowser.Descriptor.bonjour(type: entry.type, domain: "local.")
            let browser = NWBrowser(for: descriptor, using: .tcp)
            browser.browseResultsChangedHandler = { results, _ in
                for result in results {
                    if case let .service(name: name, type: _, domain: _, interface: _) = result.endpoint {
                        lock.lock()
                        if collected[name] == nil {
                            collected[name] = LANDevice(
                                ipAddress: "",
                                name: name,
                                serviceTag: entry.label,
                                latencyMs: nil
                            )
                        }
                        lock.unlock()
                    }
                }
            }
            browser.start(queue: probeQueue)
            browsers.append(browser)
        }

        try? await Task.sleep(nanoseconds: UInt64(durationSeconds * 1_000_000_000))
        for browser in browsers {
            browser.cancel()
        }

        lock.lock()
        let result = Array(collected.values)
        lock.unlock()
        return result
    }
}
