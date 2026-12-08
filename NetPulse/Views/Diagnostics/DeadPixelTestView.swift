import SwiftUI

struct DeadPixelTestView: View {
    @EnvironmentObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    let onResult: (DiagnosticStatus) -> Void

    private let colors: [(Color, String, String)] = [
        (.red, "أحمر", "Red"),
        (.green, "أخضر", "Green"),
        (.blue, "أزرق", "Blue"),
        (.white, "أبيض", "White"),
        (.black, "أسود", "Black"),
        (.gray, "رمادي", "Gray")
    ]

    @State private var index = 0
    @State private var showControls = true

    var body: some View {
        let strings = settings.strings
        let current = colors[index]

        ZStack {
            current.0
                .ignoresSafeArea()
                .onTapGesture {
                    if index < colors.count - 1 {
                        index += 1
                    } else {
                        showControls.toggle()
                    }
                }

            if showControls || index == colors.count - 1 {
                VStack {
                    HStack {
                        Text("\(settings.language == .arabic ? current.1 : current.2) (\(index + 1)/\(colors.count))")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.black.opacity(0.65)))
                        Spacer()
                        Button(strings.doneButton) { dismiss() }
                            .font(.caption.weight(.bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.black.opacity(0.65)))
                    }
                    .padding()

                    Spacer()

                    Text(settings.t("اضغط على الشاشة للتبديل بين الألوان وفحص أي نقاط ميتة", "Tap anywhere to cycle colors and inspect for dead pixels"))
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.black.opacity(0.65)))

                    HStack(spacing: 14) {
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
                    .padding()
                }
            }
        }
        .environment(\.layoutDirection, settings.language.layoutDirection)
    }
}
