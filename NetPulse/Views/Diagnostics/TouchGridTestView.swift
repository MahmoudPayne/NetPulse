import SwiftUI

struct TouchGridTestView: View {
    @EnvironmentObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    let onResult: (DiagnosticStatus) -> Void

    private let cols = 6
    private let rows = 10
    @State private var touchedCells: Set<Int> = []

    private var totalCells: Int { cols * rows }
    private var coveragePercent: Int {
        Int((Double(touchedCells.count) / Double(totalCells) * 100.0).rounded())
    }

    var body: some View {
        let strings = settings.strings

        ZStack {
            NeonTheme.backgroundTop.ignoresSafeArea()

            VStack(spacing: 10) {
                HStack {
                    Text("\(strings.testTitle(.touchGrid)) • \(coveragePercent)%")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button(strings.doneButton) { dismiss() }
                        .font(.caption.weight(.bold))
                        .foregroundColor(NeonTheme.cyan)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                GeometryReader { geo in
                    let cellW = geo.size.width / CGFloat(cols)
                    let cellH = geo.size.height / CGFloat(rows)

                    ZStack {
                        VStack(spacing: 2) {
                            ForEach(0..<rows, id: \.self) { r in
                                HStack(spacing: 2) {
                                    ForEach(0..<cols, id: \.self) { c in
                                        let id = r * cols + c
                                        let isHit = touchedCells.contains(id)
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(isHit ? NeonTheme.emerald.opacity(0.75) : Color.white.opacity(0.08))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 4)
                                                    .stroke(isHit ? NeonTheme.cyan : Color.white.opacity(0.12), lineWidth: 1)
                                            )
                                    }
                                }
                            }
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let c = Int(value.location.x / cellW)
                                let r = Int(value.location.y / cellH)
                                if c >= 0 && c < cols && r >= 0 && r < rows {
                                    touchedCells.insert(r * cols + c)
                                }
                            }
                    )
                }
                .padding(.horizontal, 10)

                HStack(spacing: 12) {
                    Button {
                        onResult(.failed)
                        dismiss()
                    } label: {
                        Text(strings.markFail)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(NeonTheme.crimson))
                    }

                    Button {
                        onResult(.passed)
                        dismiss()
                    } label: {
                        Text(strings.markPass)
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(NeonTheme.backgroundTop)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(NeonTheme.emerald))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
        .environment(\.layoutDirection, settings.language.layoutDirection)
    }
}
