import SwiftUI

struct WifiProView: View {
    @EnvironmentObject var settings: AppSettings
    @StateObject private var viewModel = WifiProViewModel()
    @State private var didInitialLoad = false

    private var speedAccent: Color {
        switch viewModel.speedPhase {
        case .testingDownload: return NeonTheme.cyan
        case .testingUpload: return NeonTheme.violet
        case .completed: return NeonTheme.emerald
        case .failed: return NeonTheme.crimson
        case .idle: return NeonTheme.cyan
        }
    }

    private var speedStatusText: String {
        let strings = settings.strings
        switch viewModel.speedPhase {
        case .idle: return strings.speedReady
        case .testingDownload: return strings.testingDownload
        case .testingUpload: return strings.testingUpload
        case .completed: return strings.speedDone
        case .failed(let msg): return msg
        }
    }

    private var gaugeProgress: Double {
        min(1.0, max(0.06, viewModel.liveMbps / 200.0))
    }

    var body: some View {
        let strings = settings.strings

        ZStack {
            LinearGradient(
                colors: [NeonTheme.backgroundTop, NeonTheme.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    TabHeaderView(
                        title: strings.wifiProTitle,
                        icon: "wifi.circle.fill",
                        accent: NeonTheme.cyan
                    )

                    // 1. Live Download & Upload Speed Test Card
                    GlassCard(accent: speedAccent, cornerRadius: 24, padding: 18) {
                        VStack(spacing: 14) {
                            HStack {
                                Text(strings.speedTestTitle)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.white)
                                Spacer()
                                Text(speedStatusText)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundColor(speedAccent)
                                    .lineLimit(1)
                            }

                            ZStack {
                                Circle()
                                    .stroke(Color.white.opacity(0.08), lineWidth: 12)
                                    .frame(width: 158, height: 158)

                                Circle()
                                    .trim(from: 0, to: gaugeProgress)
                                    .stroke(
                                        AngularGradient(
                                            colors: [NeonTheme.cyan, NeonTheme.violet, NeonTheme.emerald],
                                            center: .center
                                        ),
                                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                                    )
                                    .frame(width: 158, height: 158)
                                    .rotationEffect(.degrees(-90))
                                    .shadow(color: speedAccent.opacity(0.6), radius: 8)
                                    .animation(.easeOut(duration: 0.2), value: gaugeProgress)

                                VStack(spacing: 2) {
                                    Text(String(format: "%.1f", viewModel.liveMbps))
                                        .font(.system(size: 36, weight: .heavy, design: .rounded))
                                        .foregroundColor(.white)
                                    Text(strings.mbpsUnit)
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(speedAccent)
                                }
                            }

                            HStack(spacing: 12) {
                                SpeedResultPill(
                                    title: strings.downloadLabel,
                                    value: viewModel.downloadMbps.map { String(format: "%.1f Mbps", $0) } ?? "--",
                                    icon: "arrow.down.circle.fill",
                                    color: NeonTheme.cyan
                                )
                                SpeedResultPill(
                                    title: strings.uploadLabel,
                                    value: viewModel.uploadMbps.map { String(format: "%.1f Mbps", $0) } ?? "--",
                                    icon: "arrow.up.circle.fill",
                                    color: NeonTheme.violet
                                )
                            }

                            Button(action: { viewModel.toggleSpeedTest() }) {
                                HStack(spacing: 8) {
                                    Image(systemName: viewModel.isTestingSpeed ? "stop.circle.fill" : "speedometer")
                                    Text(viewModel.isTestingSpeed ? strings.stopSpeedTest : strings.startSpeedTest)
                                        .font(.subheadline.weight(.bold))
                                }
                                .foregroundColor(viewModel.isTestingSpeed ? .white : NeonTheme.backgroundTop)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(
                                            viewModel.isTestingSpeed
                                            ? AnyShapeStyle(NeonTheme.crimson.opacity(0.85))
                                            : AnyShapeStyle(LinearGradient(
                                                colors: [NeonTheme.cyan, NeonTheme.emerald],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            ))
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // 2. Network & Signal Proximity Details Card
                    GlassCard(accent: NeonTheme.emerald, cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(strings.networkDetailsTitle)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.white)
                                Spacer()
                                Button {
                                    viewModel.loadNetworkInfo()
                                } label: {
                                    HStack(spacing: 4) {
                                        if viewModel.isLoadingNetworkInfo {
                                            ProgressView().scaleEffect(0.7)
                                        } else {
                                            Image(systemName: "arrow.clockwise")
                                                .font(.caption.weight(.bold))
                                        }
                                        Text(strings.refreshInfo)
                                            .font(.caption.weight(.bold))
                                    }
                                    .foregroundColor(NeonTheme.emerald)
                                }
                                .buttonStyle(.plain)
                            }

                            InfoRowItem(label: strings.ispLabel, value: viewModel.publicInfo?.isp ?? "--", accent: NeonTheme.cyan)
                            InfoRowItem(label: strings.publicIPLabel, value: viewModel.publicInfo?.ip ?? "--", accent: NeonTheme.violet)
                            InfoRowItem(label: strings.cityLabel, value: viewModel.publicInfo?.locationDisplay.isEmpty == false ? (viewModel.publicInfo?.locationDisplay ?? "--") : "--", accent: NeonTheme.emerald)
                            InfoRowItem(label: strings.localIPLabel, value: viewModel.localIP ?? "--", accent: NeonTheme.cyan)
                            InfoRowItem(label: strings.gatewayLabel, value: viewModel.gatewayIP ?? "--", accent: NeonTheme.amber)

                            Divider().background(Color.white.opacity(0.12))

                            // Signal Proximity from internal router ping
                            HStack(spacing: 10) {
                                Image(systemName: "wifi")
                                    .foregroundColor(proximityColor(viewModel.signalProximity))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(strings.signalProximityLabel)
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.65))
                                    Text(strings.proximityTitle(viewModel.signalProximity))
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(proximityColor(viewModel.signalProximity))
                                }
                                Spacer()
                                if let gwPing = viewModel.gatewayPingMs {
                                    Text(String(format: "%.1f ms", gwPing))
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(Color.white.opacity(0.08)))
                                }
                            }
                        }
                    }

                    // 3. LAN Scanner Card
                    GlassCard(accent: NeonTheme.violet, cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(strings.lanScannerTitle)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(.white)
                                    if !viewModel.lanDevices.isEmpty {
                                        Text("\(viewModel.lanDevices.count)")
                                            .font(.caption2.weight(.bold))
                                            .foregroundColor(NeonTheme.violet)
                                    }
                                }
                                Spacer()
                                Button {
                                    viewModel.scanLAN()
                                } label: {
                                    HStack(spacing: 6) {
                                        if viewModel.isScanningLAN {
                                            ProgressView().scaleEffect(0.7)
                                        } else {
                                            Image(systemName: "dot.radiowaves.left.and.right")
                                                .font(.caption.weight(.bold))
                                        }
                                        Text(viewModel.isScanningLAN ? strings.scanningLan : strings.scanLanButton)
                                            .font(.caption.weight(.bold))
                                    }
                                    .foregroundColor(NeonTheme.violet)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        Capsule()
                                            .fill(NeonTheme.violet.opacity(0.16))
                                            .overlay(Capsule().stroke(NeonTheme.violet.opacity(0.55), lineWidth: 1))
                                    )
                                }
                                .buttonStyle(.plain)
                                .disabled(viewModel.isScanningLAN)
                            }

                            if viewModel.lanDevices.isEmpty {
                                Text(strings.lanEmptyHint)
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.6))
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 12)
                            } else {
                                VStack(spacing: 8) {
                                    ForEach(viewModel.lanDevices) { device in
                                        HStack(spacing: 10) {
                                            Image(systemName: device.isGateway ? "wifi.router.fill" : (device.isCurrentDevice ? "iphone" : "desktopcomputer"))
                                                .foregroundColor(device.isGateway ? NeonTheme.amber : (device.isCurrentDevice ? NeonTheme.emerald : NeonTheme.cyan))
                                                .frame(width: 24)

                                            VStack(alignment: .leading, spacing: 2) {
                                                HStack(spacing: 6) {
                                                    Text(device.name)
                                                        .font(.caption.weight(.bold))
                                                        .foregroundColor(.white)
                                                        .lineLimit(1)
                                                    if device.isCurrentDevice {
                                                        TagBadge(text: strings.thisDeviceTag, color: NeonTheme.emerald)
                                                    } else if device.isGateway {
                                                        TagBadge(text: strings.routerTag, color: NeonTheme.amber)
                                                    }
                                                }
                                                Text(device.ipAddress.isEmpty ? device.serviceTag : "\(device.ipAddress) • \(device.serviceTag)")
                                                    .font(.caption2)
                                                    .foregroundColor(.white.opacity(0.62))
                                            }

                                            Spacer()

                                            if let ms = device.latencyMs {
                                                Text(String(format: "%.1f ms", ms))
                                                    .font(.caption2.weight(.semibold))
                                                    .foregroundColor(NeonTheme.cyan)
                                            }
                                        }
                                        .padding(10)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(Color.white.opacity(0.04))
                                        )
                                    }
                                }
                            }
                        }
                    }

                    // 4. Quick Router Admin Panel Card
                    GlassCard(accent: NeonTheme.amber, cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(strings.routerAdminTitle)
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)

                            HStack(spacing: 8) {
                                ForEach(["192.168.1.1", "192.168.1.250", "192.168.0.1"], id: \.self) { ip in
                                    Button {
                                        viewModel.customRouterAddress = ip
                                        viewModel.openInAppSafari(ip)
                                    } label: {
                                        Text(ip)
                                            .font(.caption2.weight(.bold))
                                            .foregroundColor(NeonTheme.amber)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 7)
                                            .background(
                                                Capsule()
                                                    .fill(NeonTheme.amber.opacity(0.14))
                                                    .overlay(Capsule().stroke(NeonTheme.amber.opacity(0.45), lineWidth: 1))
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            HStack(spacing: 8) {
                                TextField(strings.customRouterPlaceholder, text: $viewModel.customRouterAddress)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .keyboardType(.URL)
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .padding(10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Color.white.opacity(0.06))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
                                            )
                                    )

                                Button {
                                    viewModel.openInAppSafari(viewModel.customRouterAddress)
                                } label: {
                                    Text(strings.openInAppBrowser)
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(NeonTheme.backgroundTop)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(NeonTheme.amber))
                                }
                                .buttonStyle(.plain)

                                Button {
                                    viewModel.openInExternalSafari(viewModel.customRouterAddress)
                                } label: {
                                    Image(systemName: "safari")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundColor(NeonTheme.cyan)
                                        .padding(9)
                                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(strings.openInSafari)
                            }
                        }
                    }

                    // 5. Encrypted DNS (DoH) .mobileconfig Generator Card
                    GlassCard(accent: NeonTheme.cyan, cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                Image(systemName: "lock.shield.fill")
                                    .foregroundColor(NeonTheme.cyan)
                                Text(strings.dohGeneratorTitle)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.white)
                            }

                            Text(strings.dohGeneratorSubtitle)
                                .font(.caption2)
                                .foregroundColor(.white.opacity(0.72))

                            VStack(spacing: 8) {
                                ForEach(DoHPreset.allCases) { preset in
                                    let isSelected = viewModel.selectedDoHPreset == preset
                                    Button {
                                        viewModel.selectedDoHPreset = preset
                                    } label: {
                                        HStack(spacing: 10) {
                                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                                .foregroundColor(isSelected ? NeonTheme.emerald : .white.opacity(0.45))

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(settings.language == .arabic ? preset.titleAR : preset.titleEN)
                                                    .font(.caption.weight(.bold))
                                                    .foregroundColor(.white)
                                                Text(settings.language == .arabic ? preset.subtitleAR : preset.subtitleEN)
                                                    .font(.caption2)
                                                    .foregroundColor(.white.opacity(0.65))
                                            }
                                            Spacer()
                                            Text("DoH")
                                                .font(.caption2.weight(.bold))
                                                .foregroundColor(isSelected ? NeonTheme.emerald : NeonTheme.cyan)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 3)
                                                .background(Capsule().fill(Color.white.opacity(0.08)))
                                        }
                                        .padding(10)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(isSelected ? NeonTheme.cyan.opacity(0.12) : Color.white.opacity(0.04))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .stroke(isSelected ? NeonTheme.cyan.opacity(0.55) : Color.clear, lineWidth: 1)
                                                )
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Button {
                                viewModel.generateAndShareDoHProfile()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "square.and.arrow.up")
                                    Text(strings.exportMobileConfigButton)
                                        .font(.caption.weight(.bold))
                                }
                                .foregroundColor(NeonTheme.backgroundTop)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(LinearGradient(
                                            colors: [NeonTheme.cyan, NeonTheme.violet],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        ))
                                )
                            }
                            .buttonStyle(.plain)

                            if let dohErr = viewModel.dohErrorMessage {
                                Text(dohErr)
                                    .font(.caption2)
                                    .foregroundColor(NeonTheme.crimson)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(strings.dohInstallStepsTitle)
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(NeonTheme.cyan)
                                Text(strings.dohInstallStepsBody)
                                    .font(.caption2)
                                    .foregroundColor(.white.opacity(0.75))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
        }
        .sheet(isPresented: $viewModel.showSafariSheet) {
            if let url = viewModel.activeRouterURL {
                SafariSheetView(url: url)
                    .ignoresSafeArea()
            }
        }
        .sheet(isPresented: $viewModel.showShareSheet) {
            if let url = viewModel.generatedProfileURL {
                ShareSheetView(activityItems: [url])
            }
        }
        .task {
            if !didInitialLoad {
                didInitialLoad = true
                viewModel.loadNetworkInfo()
            }
        }
    }

    private func proximityColor(_ level: SignalProximityLevel) -> Color {
        switch level {
        case .excellent: return NeonTheme.emerald
        case .good: return NeonTheme.cyan
        case .fair: return NeonTheme.amber
        case .weak: return NeonTheme.crimson
        case .unknown: return .white.opacity(0.6)
        }
    }
}

private struct SpeedResultPill: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.65))
                Text(value)
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white)
            }
            Spacer()
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(color.opacity(0.1))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(color.opacity(0.3), lineWidth: 1))
        )
    }
}

private struct InfoRowItem: View {
    let label: String
    let value: String
    let accent: Color

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.white.opacity(0.68))
            Spacer()
            Text(value)
                .font(.caption.weight(.bold))
                .foregroundColor(accent)
                .multilineTextAlignment(.trailing)
        }
    }
}

private struct TagBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.18)))
    }
}
