import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @State private var showServerSheet = false
    @State private var didInitialProbe = false

    var body: some View {
        let strings = viewModel.strings

        ZStack {
            // Deep Dark Background + Subtle Neon Ambient Glows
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
                    // 1. Top Bar (Connection Type, App Name, AR/EN Toggle)
                    TopBarView(
                        connectionType: viewModel.connectionType,
                        isConnected: viewModel.isNetworkAvailable,
                        language: viewModel.language,
                        strings: strings,
                        onToggleLanguage: { viewModel.toggleLanguage() }
                    )

                    // 2. Automatic Alert Banner when Jitter > 30ms or Offline
                    if !viewModel.isNetworkAvailable || viewModel.isHighJitter {
                        JitterAlertBanner(
                            jitterMs: viewModel.jitterMs ?? 0,
                            isOffline: !viewModel.isNetworkAvailable,
                            strings: strings
                        )
                    }

                    // 3. Center Big Neon Circular Ping Gauge + Live Toggle
                    NeonPingGaugeView(
                        currentPingMs: viewModel.currentPingMs,
                        lastPingFailed: viewModel.lastPingFailed,
                        isMonitoring: viewModel.isMonitoring,
                        selectedProtocol: viewModel.selectedProtocol,
                        strings: strings,
                        onToggleMonitoring: { viewModel.toggleMonitoring() }
                    )

                    // 4. 4 Cards Grid: Stability %, Jitter ms, Thermal State, Selected Server
                    MetricsGridView(
                        stabilityPercent: viewModel.stabilityPercent,
                        jitterMs: viewModel.jitterMs,
                        isHighJitter: viewModel.isHighJitter,
                        thermalLevel: viewModel.thermalLevel,
                        selectedServer: viewModel.selectedServer,
                        language: viewModel.language,
                        strings: strings,
                        onTapServer: { showServerSheet = true }
                    )

                    // 5. Live Connection Stability Wave Chart (Last 30 readings + Min/Avg/Score + Instant Ping)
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
        .environment(\.layoutDirection, viewModel.language.layoutDirection)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showServerSheet) {
            ServerPickerSheet(viewModel: viewModel)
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
    }
}
