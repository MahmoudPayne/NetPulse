import SwiftUI

struct ServerPickerSheet: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let strings = viewModel.strings

        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [NeonTheme.backgroundTop, NeonTheme.backgroundBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        // Ping Protocol Selector (TCP vs HTTP)
                        GlassCard(accent: NeonTheme.cyan, cornerRadius: 20, padding: 14) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(strings.protocolLabel)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.white)

                                Picker(strings.protocolLabel, selection: Binding(
                                    get: { viewModel.selectedProtocol },
                                    set: { viewModel.selectProtocol($0) }
                                )) {
                                    ForEach(PingProtocol.allCases) { proto in
                                        Text(proto.rawValue).tag(proto)
                                    }
                                }
                                .pickerStyle(.segmented)

                                Text(
                                    viewModel.selectedProtocol == .tcp
                                    ? strings.protocolDescriptionTCP
                                    : strings.protocolDescriptionHTTP
                                )
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                            }
                        }

                        // Real Server Presets
                        VStack(spacing: 10) {
                            ForEach(ServerNode.presets) { server in
                                let isSelected = server.id == viewModel.selectedServer.id
                                Button {
                                    viewModel.selectServer(server)
                                    dismiss()
                                } label: {
                                    GlassCard(
                                        accent: isSelected ? NeonTheme.emerald : NeonTheme.violet,
                                        cornerRadius: 18,
                                        padding: 14
                                    ) {
                                        HStack(spacing: 12) {
                                            Text(server.flag)
                                                .font(.title2)

                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(server.localizedName(for: viewModel.language))
                                                    .font(.subheadline.weight(.bold))
                                                    .foregroundColor(.white)
                                                Text(server.localizedSubtitle(for: viewModel.language))
                                                    .font(.caption)
                                                    .foregroundColor(.white.opacity(0.65))
                                            }

                                            Spacer()

                                            Text(server.regionTag)
                                                .font(.caption2.weight(.bold))
                                                .foregroundColor(isSelected ? NeonTheme.emerald : NeonTheme.cyan)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(
                                                    Capsule()
                                                        .fill(Color.white.opacity(0.08))
                                                )

                                            if isSelected {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.title3)
                                                    .foregroundColor(NeonTheme.emerald)
                                            }
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle(strings.selectServerTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(strings.doneButton) {
                        dismiss()
                    }
                    .foregroundColor(NeonTheme.cyan)
                    .fontWeight(.bold)
                }
            }
        }
        .environment(\.layoutDirection, viewModel.language.layoutDirection)
        .preferredColorScheme(.dark)
    }
}
