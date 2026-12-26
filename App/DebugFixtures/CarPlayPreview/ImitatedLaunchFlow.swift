#if DEBUG
import CarPlayFeature
import DesignSystem
import OnsarjDomain
import SwiftUI

/// Araçtan başlatmanın taklidi: açılış listesi ve batarya listesi (`CPListTemplate`), planların özeti ve "Başlat"
/// (harita şablonunun yolculuk önizlemesi) ve hata uyarısı (`CPAlertTemplate`). Akış ve metinler gerçek koddur
/// (`CarPlayLaunchModel`, `CarPlayLaunchText`); yalnızca çizim taklittir. UI testi satırlara kimlikle basar.
struct ImitatedLaunchFlow: View {
    let model: CarPlayLaunchModel
    @State private var selectedPlan: RoutePlan.ID?

    var body: some View {
        switch model.phase {
        case .closed:
            EmptyView()
        case .loading, .blocked, .list, .planning:
            listScreen
        case .places(let places):
            templateScreen(title: CarPlayLaunchText.placesTitle, back: model.showList) {
                ForEach(places) { entry in planRow(entry) }
            }
        case .battery(_, let suggested):
            batteryScreen(suggested: suggested)
        case .preview(let entry, let plans):
            previewCard(entry, plans: plans)
        case .starting:
            card { Text(verbatim: CarPlayLaunchText.loading) }
        case .failed(_, let failure):
            failureCard(failure)
        }
    }

    // MARK: - Liste

    private var listScreen: some View {
        templateScreen(title: CarPlayLaunchText.title, back: model.close) {
            switch model.phase {
            case .loading:
                emptyText(CarPlayLaunchText.loading, message: nil)
            case .blocked(let blocker):
                let text = CarPlayLaunchText.blocked(blocker)
                emptyText(text.title, message: text.message)
            case .list(let entries) where entries.isEmpty:
                let text = CarPlayLaunchText.empty(entries)
                emptyText(text.title, message: text.message)
            case .list(let entries):
                rows(entries)
            case .planning(let entry):
                Text(verbatim: "\(entry.title) · \(CarPlayLaunchText.loading)")
                    .font(Typography.caption)
                    .accessibilityIdentifier("carplay.preview.launch.planning")
            default:
                EmptyView()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("carplay.preview.launch")
    }

    @ViewBuilder
    private func rows(_ entries: CarPlayLaunchEntries) -> some View {
        if let resume = entries.resume {
            sectionHeader(CarPlayLaunchText.resumeSection)
            row(
                CarPlayLaunchText.resumeTitle(resume), detail: CarPlayLaunchText.resumeDetail,
                identifier: "carplay.preview.launch.resume"
            ) {
                Task { await model.resume() }
            }
        }
        ForEach(entries.shortcuts) { entry in planRow(entry) }
        if !entries.recent.isEmpty { section(CarPlayLaunchText.recentSection, entries.recent) }
        if !entries.saved.isEmpty { section(CarPlayLaunchText.savedSection, entries.saved) }
        if !entries.places.isEmpty {
            row(CarPlayLaunchText.placesTitle + " ›", detail: nil, identifier: "carplay.preview.launch.places") {
                model.showPlaces()
            }
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ entries: [CarPlayPlanEntry]) -> some View {
        sectionHeader(title)
        ForEach(entries) { entry in planRow(entry) }
    }

    private func planRow(_ entry: CarPlayPlanEntry) -> some View {
        row(entry.title, detail: entry.detail, identifier: "carplay.preview.launch.\(entry.id)") {
            Task { await model.select(entry) }
        }
    }

    // MARK: - Batarya

    private func batteryScreen(suggested: Int?) -> some View {
        templateScreen(title: CarPlayLaunchText.batteryTitle, back: model.showList) {
            let options = CarPlayLaunchText.batteryOptions(suggested: suggested)
            ForEach(Array(options.enumerated()), id: \.element) { index, percent in
                row(
                    CarPlayPromptContent.batteryLabel(percent),
                    detail: index == 0 ? CarPlayLaunchText.batteryNote(suggested: suggested) : nil,
                    identifier: "carplay.preview.launch.battery.\(percent)"
                ) {
                    Task { await model.chooseBattery(percent) }
                }
            }
        }
    }

    // MARK: - Özet ve "Başlat"

    /// Özet: üstte hedef ve "Başlat", altında kaydırılan rota seçenekleri; geniş ve alçak ekranda da sığar.
    private func previewCard(_ entry: CarPlayPlanEntry, plans: [RoutePlan]) -> some View {
        let selected = plans.first { $0.id == selectedPlan } ?? plans.first
        return VStack(alignment: .leading, spacing: Spacing.xs) {
            barButton(CarPlayLaunchText.cancel, identifier: "carplay.preview.launch.cancel", action: model.showList)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                previewHeader(entry, selected: selected)
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(plans) { plan in
                            choice(plan, isSelected: plan.id == selected?.id)
                        }
                    }
                }
            }
            .foregroundStyle(Theme.textPrimary)
            .padding(Spacing.sm)
            .background(Theme.backgroundElevated, in: RoundedRectangle(cornerRadius: Radius.card))
            .containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in width / 2 }
        }
        .padding(Spacing.sm)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onChange(of: entry) { selectedPlan = nil }
    }

    /// Hedefin adı ve "Başlat".
    private func previewHeader(_ entry: CarPlayPlanEntry, selected: RoutePlan?) -> some View {
        HStack(spacing: Spacing.sm) {
            if let selected {
                Text(verbatim: CarPlayLaunchText.destinationName(selected, entry: entry))
                    .font(Typography.buttonSmall)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            barButton(CarPlayLaunchText.start, identifier: "carplay.preview.launch.start") {
                guard let selected else { return }
                Task { await model.start(selected.id) }
            }
        }
    }

    /// Rota seçeneği: özet ve süre/mesafe; seçili olmayan soluk.
    private func choice(_ plan: RoutePlan, isSelected: Bool) -> some View {
        Button {
            selectedPlan = plan.id
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: CarPlayLaunchText.summary(plan).first ?? "")
                Text(verbatim: CarPlayLaunchText.details(plan))
                    .foregroundStyle(Theme.textSecondary)
            }
            .font(Typography.caption)
            .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
            .opacity(isSelected ? 1 : Self.dimmed)
        }
        .buttonStyle(.plain)
    }

    private func failureCard(_ failure: CarPlayLaunchFailure) -> some View {
        card {
            Text(verbatim: CarPlayLaunchText.failure(failure))
                .font(Typography.buttonSmall)
            HStack(spacing: Spacing.xs) {
                if failure.isRetryable {
                    barButton(CarPlayLaunchText.retry, identifier: "carplay.preview.launch.retry") {
                        Task { await model.retry() }
                    }
                }
                barButton(CarPlayLaunchText.close, identifier: "carplay.preview.launch.close", action: model.showList)
            }
        }
        .accessibilityIdentifier("carplay.preview.launch.failure")
    }

    // MARK: - Parçalar

    private static let dimmed = 0.5

    private func templateScreen<Content: View>(
        title: String, back: @escaping () -> Void, @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(spacing: Spacing.sm) {
                barButton("‹", identifier: "carplay.preview.launch.back", action: back)
                Text(verbatim: title).font(Typography.buttonSmall)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) { content() }
            }
        }
        .padding(Spacing.sm)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.backgroundPrimary)
        .foregroundStyle(Theme.textPrimary)
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(verbatim: title)
            .font(Typography.caption)
            .foregroundStyle(Theme.textSecondary)
            .padding(.top, Spacing.xs)
    }

    private func row(
        _ title: String, detail: String?, identifier: String, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: title).font(Typography.caption)
                if let detail {
                    Text(verbatim: detail).font(Typography.caption).foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func emptyText(_ title: String, message: String?) -> some View {
        VStack(spacing: Spacing.xs) {
            Text(verbatim: title).font(Typography.buttonSmall)
            if let message, !message.isEmpty {
                Text(verbatim: message).font(Typography.caption).foregroundStyle(Theme.textSecondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.top, Spacing.lg)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("carplay.preview.launch.empty")
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) { content() }
            .foregroundStyle(Theme.textPrimary)
            .padding(Spacing.sm)
            .background(Theme.backgroundElevated, in: RoundedRectangle(cornerRadius: Radius.card))
            .containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in width / 2 }
            .padding(Spacing.sm)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }

    private func barButton(_ title: String, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(Typography.buttonSmall)
                .padding(.horizontal, Spacing.md)
                .frame(minHeight: Spacing.minTapTarget)
                .background(Theme.backgroundSheet, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}
#endif
