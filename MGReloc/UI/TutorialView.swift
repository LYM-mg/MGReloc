import SwiftUI

struct TutorialView: View {
    private struct Step: Identifiable {
        let number: Int
        let title: String
        let detail: String

        var id: Int { number }
    }

    private var steps: [Step] {
        (0...9).map { number in
            Step(
                number: number,
                title: L10n.tr("guide.step.\(number).title"),
                detail: L10n.tr("guide.step.\(number).detail")
            )
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 18) {
                Text(L10n.tr("guide.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)

                ForEach(steps) { step in
                    VStack(alignment: .leading, spacing: 12) {
                        Image("TutorialStep\(String(format: "%02d", step.number))")
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .accessibilityLabel(L10n.format("guide.step.accessibility", step.number, step.title))

                        VStack(alignment: .leading, spacing: 5) {
                            Text(step.title)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text(step.detail)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 4)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(MGRelocTheme.emerald.opacity(0.12), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.05), radius: 12, y: 5)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(L10n.tr("guide.title"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
