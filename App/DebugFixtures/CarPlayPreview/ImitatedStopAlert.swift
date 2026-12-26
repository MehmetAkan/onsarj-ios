#if DEBUG
import CarPlayFeature
import DesignSystem
import SwiftUI

/// Araçtaki durak uyarısının (`CPNavigationAlert`) ve batarya listesinin (`CPListTemplate`) taklidi. İçerik ve
/// düğmelerin işi gerçek koddur (`CarPlayPromptContent`, `CarPlayStopActions.perform`); yalnızca çizim taklittir.
/// Apple uyarının en uzun sığan çeşidini seçer; burada en uzun çeşit gösterilir. UI testi düğmelere kimlikle basar.
struct ImitatedStopAlert: View {
    let prompt: CarPlayStopPrompt
    let actions: CarPlayStopActions
    @State private var choice: CarPlayBatteryChoice?

    var body: some View {
        let content = CarPlayPromptContent(prompt)
        VStack(alignment: .leading, spacing: Spacing.xs) {
            if let choice {
                batteryList(choice)
            } else {
                Text(verbatim: content.titles.first ?? "")
                    .font(Typography.buttonSmall)
                if let subtitle = content.subtitles.first {
                    Text(verbatim: subtitle)
                        .font(Typography.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                HStack(spacing: Spacing.xs) {
                    button(content.primary, identifier: "carplay.preview.alert.primary")
                    if let secondary = content.secondary {
                        button(secondary, identifier: "carplay.preview.alert.secondary")
                    }
                }
            }
        }
        .foregroundStyle(Theme.textPrimary)
        .padding(Spacing.sm)
        .background(Theme.backgroundElevated, in: RoundedRectangle(cornerRadius: Radius.card))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("carplay.preview.alert")
        .onChange(of: prompt.identity) { choice = nil }
    }

    private func button(_ button: CarPlayPromptContent.Button, identifier: String) -> some View {
        Button {
            choice = actions.perform(button.action, for: prompt)
        } label: {
            Text(verbatim: button.title)
                .font(Typography.caption)
                .padding(.horizontal, Spacing.sm)
                .frame(minHeight: Spacing.minTapTarget)
                .background(Theme.backgroundSheet, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func batteryList(_ choice: CarPlayBatteryChoice) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.xs) {
                ForEach(Array(choice.options.enumerated()), id: \.element) { index, percent in
                    Button {
                        self.choice = nil
                        choice.pick(percent)
                    } label: {
                        VStack(spacing: 0) {
                            Text(verbatim: CarPlayPromptContent.batteryLabel(percent))
                                .font(Typography.caption)
                            if index == 0, let note = choice.suggestionNote {
                                Text(verbatim: note)
                                    .font(Typography.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .padding(.horizontal, Spacing.sm)
                        .frame(minHeight: Spacing.minTapTarget)
                        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.button))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("carplay.preview.battery.\(percent)")
                }
            }
        }
    }
}
#endif
