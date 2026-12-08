import SwiftUI

struct ContentView: View {
    @EnvironmentObject var settings: AppSettings
    @StateObject private var viewModel = DashboardViewModel()
    @State private var showServerSheet = false
    @State private var didInitialProbe = false

    var body: some View {
        let strings = settings.strings

        ZStack {
            LinearGradient(
                colors: [NeonTheme.backgroundTop, NeonTheme.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(NeonTheme.cyan.opacity(0.14))
                .frame(width: 280, height: 280)
                .blur(radius: 90)
                .offset(x: -120, y: -260)
                .ignoresSafeArea()

            Circle()
                .fill(NeonTheme.violet.opacity(0.15))
                .frame(width: 300, height: 300)
                .blur(radius: 100)
                .offset(x: 130, y: 270)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    TopBarView(
                        connectionType: viewModel.connectionType,
                        isConnected: viewModel.isNetworkAvailable,
                        language: settings.language,
                        strings: strings,
                        onToggleLanguage: { settings.toggleLanguage() }
                    )

                    if !viewModel.isNetworkAvailable || viewModel.isHighJitter {
                        JitterAlertBanner(
                            jitterMs: viewModel.jitterMs ?? 0,
                            isOffline: !viewModel.isNetworkAvailable,
                            strings: strings
                        )
                    }

                    NeonPingGaugeView(
                        currentPingMs: viewModel.currentPingMs,
                        lastPingFailed: viewModel.lastPingFailed,
                        isMonitoring: viewModel.isMonitoring,
                        selectedProtocol: viewModel.selectedProtocol,
                        strings: strings,
                        onToggleMonitoring: { viewModel.toggleMonitoring() }
                    )

                    MetricsGridView(
                        stabilityPercent: viewModel.stabilityPercent,
                        jitterMs: viewModel.jitterMs,
                        isHighJitter: viewModel.isHighJitter,
                        thermalLevel: viewModel.thermalLevel,
                        selectedServer: viewModel.selectedServer,
                        language: settings.language,
                        strings: strings,
                        onTapServer: { showServerSheet = true }
                    )

                    StabilityChartView(
                        readings: viewModel.readings,
                        minPingMs: viewModel.minPingMs,
                        avgPingMs: viewModel.avgPingMs,
                        scorePercent: viewModel.chartScorePercent,
                        isMeasuringSingle: viewModel.isMeasuringSingle,
                        strings: strings,
                        onInstantPing: { viewModel.measureInstantPing() }
                    )
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: viewModel.isHighJitter)
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: viewModel.isNetworkAvailable)
        }
        .sheet(isPresented: $showServerSheet) {
            ServerPickerSheet(viewModel: viewModel)
                .environmentObject(settings)
        }
        .task {
            if !didInitialProbe {
                didInitialProbe = true
                viewModel.measureInstantPing()
            }
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(AppSettings())
    }
}
