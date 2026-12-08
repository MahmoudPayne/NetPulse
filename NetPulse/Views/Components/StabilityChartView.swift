import SwiftUI
import Charts

struct StabilityChartView: View {
    let readings: [PingReading]
    let minPingMs: Double?
    let avgPingMs: Double?
    let scorePercent: Int?
    let isMeasuringSingle: Bool
    let strings: AppStrings
    let onInstantPing: () -> Void

    private var validReadings: [(offset: Int, latency: Double)] {
        readings.enumerated().compactMap { idx, item in
            guard let ms = item.latencyMs else { return nil }
            return (offset: idx + 1, latency: ms)
        }
    }

    private var failedReadings: [Int] {
        readings.enumerated().compactMap { idx, item in
            item.latencyMs == nil ? (idx + 1) : nil
        }
    }

    private var yDomainMax: Double {
        let peak = validReadings.map(\.latency).max() ?? 100
        return max(60, (peak * 1.25).rounded(.up))
    }

    var body: some View {
        GlassCard(accent: NeonTheme.cyan, cornerRadius: 24, padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                // Header + Instant Ping Button
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(strings.chartTitle)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                        Text(strings.last30Readings)
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.6))
                    }

                    Spacer()

                    Button(action: onInstantPing) {
                        HStack(spacing: 5) {
                            if isMeasuringSingle {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: NeonTheme.cyan))
                                    .scaleEffect(0.7)
                            } else {
                                Image(systemName: "bolt.fill")
                                    .font(.caption.weight(.bold))
                            }
                            Text(isMeasuringSingle ? strings.measuringNow : strings.instantPingButton)
                                .font(.caption.weight(.bold))
                        }
                        .foregroundColor(NeonTheme.cyan)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(NeonTheme.cyan.opacity(0.14))
                                .overlay(
                                    Capsule()
                                        .stroke(NeonTheme.cyan.opacity(0.55), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(isMeasuringSingle)
                }

                // Swift Charts Live Stability Wave
                if readings.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "chart.xyaxis.line")
                            .font(.title2)
                            .foregroundColor(NeonTheme.cyan.opacity(0.6))
                        Text(strings.noChartData)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 150)
                } else {
                    Chart {
                        ForEach(validReadings, id: \.offset) { point in
                            AreaMark(
                                x: .value("Sample", point.offset),
                                y: .value("Ping", point.latency)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [
                                        NeonTheme.cyan.opacity(0.42),
                                        NeonTheme.violet.opacity(0.14),
                                        Color.clear
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("Sample", point.offset),
                                y: .value("Ping", point.latency)
                            )
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [NeonTheme.emerald, NeonTheme.cyan],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                        }

                        if let avg = avgPingMs {
                            RuleMark(y: .value("Average", avg))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .foregroundStyle(NeonTheme.amber.opacity(0.55))
                        }

                        ForEach(failedReadings, id: \.self) { failedIdx in
                            PointMark(
                                x: .value("Failed", failedIdx),
                                y: .value("Timeout", yDomainMax * 0.9)
                            )
                            .symbolSize(45)
                            .foregroundStyle(NeonTheme.crimson)
                        }
                    }
                    .chartXScale(domain: 1...max(2, readings.count))
                    .chartYScale(domain: 0...yDomainMax)
                    .chartXAxis(.hidden)
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 4]))
                                .foregroundStyle(Color.white.opacity(0.12))
                            AxisValueLabel {
                                if let num = value.as(Double.self) {
                                    Text("\(Int(num))")
                                        .font(.caption2)
                                        .foregroundColor(.white.opacity(0.55))
                                }
                            }
                        }
                    }
                    .frame(height: 150)
                }

                Divider()
                    .background(Color.white.opacity(0.12))

                // Summary Strip: Min / Avg / Score %
                HStack(spacing: 0) {
                    SummaryStatColumn(
                        title: strings.minLabel,
                        value: minPingMs.map { "\(Int($0.rounded())) ms" } ?? "--",
                        color: NeonTheme.emerald
                    )

                    Spacer()

                    SummaryStatColumn(
                        title: strings.avgLabel,
                        value: avgPingMs.map { "\(Int($0.rounded())) ms" } ?? "--",
                        color: NeonTheme.cyan
                    )

                    Spacer()

                    SummaryStatColumn(
                        title: strings.scoreLabel,
                        value: scorePercent.map { "\($0)%" } ?? "--%",
                        color: NeonTheme.violet
                    )
                }
            }
        }
    }
}

private struct SummaryStatColumn: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.white.opacity(0.6))
            Text(value)
                .font(.subheadline.weight(.bold))
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
    }
}
