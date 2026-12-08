import SwiftUI
import Charts
import UniformTypeIdentifiers

struct BatterySealView: View {
    @EnvironmentObject var settings: AppSettings
    @StateObject private var viewModel = BatterySealViewModel()

    private let specColumns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        let strings = settings.strings
        let info = viewModel.deviceInfo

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
                        title: strings.batterySealTitle,
                        icon: "battery.100.bolt",
                        accent: NeonTheme.emerald
                    )

                    // 1. Device Hardware Specs
                    GlassCard(accent: NeonTheme.cyan, cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(strings.deviceInfoTitle)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.white)
                                Spacer()
                                Button {
                                    viewModel.refreshDeviceInfo()
                                } label: {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(NeonTheme.cyan)
                                }
                                .buttonStyle(.plain)
                            }

                            LazyVGrid(columns: specColumns, spacing: 10) {
                                SpecTile(title: strings.modelLabel, value: info.modelName, accent: NeonTheme.cyan)
                                SpecTile(title: strings.iosVersionLabel, value: info.iosVersion, accent: NeonTheme.violet)
                                SpecTile(
                                    title: strings.storageLabel,
                                    value: String(format: "%.0f / %.0f GB", info.freeStorageGB, info.totalStorageGB),
                                    accent: NeonTheme.emerald
                                )
                                SpecTile(
                                    title: strings.ramLabel,
                                    value: String(format: "%.1f GB", info.totalRamGB),
                                    accent: NeonTheme.amber
                                )
                                SpecTile(
                                    title: strings.batteryLabel,
                                    value: "\(info.batteryPercent)% • \(settings.language == .arabic ? info.batteryStateTextAR : info.batteryStateTextEN)",
                                    accent: info.isCharging ? NeonTheme.emerald : NeonTheme.cyan
                                )
                                SpecTile(
                                    title: strings.thermalTitle,
                                    value: viewModel.thermalLevel.localizedTitle(for: settings.language),
                                    accent: NeonTheme.colorForThermal(viewModel.thermalLevel)
                                )
                            }
                        }
                    }

                    // 2. Apple Analytics Battery Reader
                    GlassCard(accent: NeonTheme.emerald, cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(strings.analyticsTitle)
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)

                            Button {
                                viewModel.showFileImporter = true
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "doc.badge.plus")
                                    Text(strings.importAnalyticsButton)
                                        .font(.caption.weight(.bold))
                                }
                                .foregroundColor(NeonTheme.backgroundTop)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(LinearGradient(
                                            colors: [NeonTheme.emerald, NeonTheme.cyan],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        ))
                                )
                            }
                            .buttonStyle(.plain)

                            if let result = viewModel.analyticsResult {
                                Text(result.fileName)
                                    .font(.caption2)
                                    .foregroundColor(.white.opacity(0.6))
                                    .lineLimit(1)

                                LazyVGrid(columns: specColumns, spacing: 10) {
                                    SpecTile(
                                        title: strings.cycleCountLabel,
                                        value: result.cycleCount.map { "\($0)" } ?? "--",
                                        accent: NeonTheme.cyan
                                    )
                                    SpecTile(
                                        title: strings.realHealthLabel,
                                        value: result.calculatedHealthPercent.map { String(format: "%.1f%%", $0) } ?? "--",
                                        accent: NeonTheme.emerald
                                    )
                                    SpecTile(
                                        title: strings.actualCapacityLabel,
                                        value: result.effectiveCurrentCapacity.map { "\($0) mAh" } ?? "--",
                                        accent: NeonTheme.violet
                                    )
                                    SpecTile(
                                        title: strings.designCapacityLabel,
                                        value: result.designCapacity.map { "\($0) mAh" } ?? "--",
                                        accent: NeonTheme.amber
                                    )
                                }
                            }

                            if let err = viewModel.analyticsError {
                                Text(err)
                                    .font(.caption)
                                    .foregroundColor(NeonTheme.crimson)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(strings.analyticsStepsTitle)
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(NeonTheme.emerald)
                                Text(strings.analyticsStepsBody)
                                    .font(.caption2)
                                    .foregroundColor(.white.opacity(0.75))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
                        }
                    }

                    // 3. Barometer Water-Seal Test
                    GlassCard(accent: NeonTheme.violet, cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(strings.barometerTitle)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.white)
                                Spacer()
                                Button {
                                    if viewModel.barometer.isRunning {
                                        viewModel.barometer.stop()
                                    } else {
                                        viewModel.barometer.start()
                                    }
                                } label: {
                                    Text(viewModel.barometer.isRunning ? strings.stopSealTest : strings.startSealTest)
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(viewModel.barometer.isRunning ? .white : NeonTheme.backgroundTop)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(
                                            Capsule()
                                                .fill(viewModel.barometer.isRunning ? NeonTheme.crimson : NeonTheme.violet)
                                        )
                                }
                                .buttonStyle(.plain)
                            }

                            Text(strings.barometerSubtitle)
                                .font(.caption2)
                                .foregroundColor(.white.opacity(0.7))

                            HStack(spacing: 12) {
                                SpecTile(
                                    title: strings.currentPressureLabel,
                                    value: viewModel.barometer.currentPressureHPa.map { String(format: "%.2f hPa", $0) } ?? "--",
                                    accent: NeonTheme.cyan
                                )
                                SpecTile(
                                    title: strings.peakDeltaLabel,
                                    value: String(format: "+%.2f hPa", viewModel.barometer.peakDeltaHPa),
                                    accent: viewModel.barometer.peakDeltaHPa >= 0.15 ? NeonTheme.emerald : NeonTheme.amber
                                )
                            }

                            if !viewModel.barometer.samples.isEmpty {
                                Chart(viewModel.barometer.samples) { sample in
                                    AreaMark(
                                        x: .value("Sample", sample.index),
                                        y: .value("Delta", sample.deltaHPa)
                                    )
                                    .interpolationMethod(.catmullRom)
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [NeonTheme.violet.opacity(0.45), Color.clear],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )

                                    LineMark(
                                        x: .value("Sample", sample.index),
                                        y: .value("Delta", sample.deltaHPa)
                                    )
                                    .interpolationMethod(.catmullRom)
                                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                                    .foregroundStyle(NeonTheme.cyan)
                                }
                                .chartXAxis(.hidden)
                                .frame(height: 120)
                            }

                            Text(strings.sealVerdictText(viewModel.barometer.verdict))
                                .font(.caption.weight(.semibold))
                                .foregroundColor(verdictColor(viewModel.barometer.verdict))
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(verdictColor(viewModel.barometer.verdict).opacity(0.12))
                                )
                        }
                    }

                    // 4. Pre-Purchase Anti-Tampering Checklist
                    GlassCard(accent: NeonTheme.amber, cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(strings.checklistTitle)
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)

                            ForEach(viewModel.checklist) { item in
                                Button {
                                    viewModel.toggleChecklistItem(item.id)
                                } label: {
                                    HStack(alignment: .top, spacing: 10) {
                                        Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(item.isChecked ? NeonTheme.emerald : .white.opacity(0.45))
                                            .font(.title3)

                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(settings.language == .arabic ? item.titleAR : item.titleEN)
                                                .font(.caption.weight(.bold))
                                                .foregroundColor(.white)
                                            Text(settings.language == .arabic ? item.detailAR : item.detailEN)
                                                .font(.caption2)
                                                .foregroundColor(.white.opacity(0.68))
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        Spacer()
                                    }
                                    .padding(10)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.04)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
        }
        .fileImporter(
            isPresented: $viewModel.showFileImporter,
            allowedContentTypes: [.item, .json, .plainText],
            allowsMultipleSelection: false
        ) { result in
            viewModel.handleImportedFile(result)
        }
    }

    private func verdictColor(_ verdict: SealTestVerdict) -> Color {
        switch verdict {
        case .likelyIntact: return NeonTheme.emerald
        case .weakOrOpened: return NeonTheme.amber
        case .unavailable: return NeonTheme.crimson
        case .measuring: return NeonTheme.cyan
        case .idle: return .white.opacity(0.75)
        }
    }
}

private struct SpecTile: View {
    let title: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.white.opacity(0.62))
            Text(value)
                .font(.caption.weight(.bold))
                .foregroundColor(accent)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(accent.opacity(0.25), lineWidth: 1)
                )
        )
    }
}
