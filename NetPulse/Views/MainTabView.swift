import SwiftUI
import UIKit

struct MainTabView: View {
    @StateObject private var settings = AppSettings()
    @State private var selectedTab = 0

    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()
        appearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        appearance.backgroundColor = UIColor(red: 0.03, green: 0.05, blue: 0.11, alpha: 0.85)
        appearance.shadowColor = UIColor(white: 1.0, alpha: 0.12)

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        let strings = settings.strings

        TabView(selection: $selectedTab) {
            ContentView()
                .tabItem {
                    Label(strings.tabPulse, systemImage: "waveform.path.ecg")
                }
                .tag(0)

            WifiProView()
                .tabItem {
                    Label(strings.tabWifiPro, systemImage: "wifi.circle.fill")
                }
                .tag(1)

            BatterySealView()
                .tabItem {
                    Label(strings.tabBatterySeal, systemImage: "battery.100.bolt")
                }
                .tag(2)

            DiagnosticsView()
                .tabItem {
                    Label(strings.tabDiagnostics, systemImage: "wrench.and.screwdriver.fill")
                }
                .tag(3)
        }
        .tint(NeonTheme.cyan)
        .environmentObject(settings)
        .environment(\.layoutDirection, settings.language.layoutDirection)
        .preferredColorScheme(.dark)
    }
}
