import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Plan beklenirken hesabın adımları: "Rota hesaplanıyor → Duraklar seçiliyor → Doğrulanıyor".
///
/// Biten adımın yanında onay, süren adımın yanında dönen gösterge vardır; sıradaki adımlar soluk yazılır. Aşama
/// henüz bildirilmediyse (`nil` ya da sırada) ilk adım sürüyor görünür. Adımlar değişirken yumuşak geçiş yapar
/// (hareket azaltma açıksa yalnızca soluklaşma).
struct PlanStageProgress: View {
    let stage: RoutePlanStage?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Ekranda gösterilen adımlar; `queued` ayrı adım değildir.
    private static let steps: [RoutePlanStage] = [.routing, .optimizing, .verifying]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            ForEach(Self.steps, id: \.self) { step in
                row(step, status: status(of: step))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(reduceMotion ? .easeInOut : .spring(duration: 0.35), value: stage)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("routePlanning.stages")
    }

    private enum Status {
        case done
        case current
        case pending
    }

    private func status(of step: RoutePlanStage) -> Status {
        let current = max(stage ?? .routing, .routing)
        if step < current { return .done }
        return step == current ? .current : .pending
    }

    private func row(_ step: RoutePlanStage, status: Status) -> some View {
        HStack(spacing: Spacing.sm) {
            ZStack {
                AppIcon.checkmark
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.textPrimary)
                    .opacity(status == .done ? 1 : 0)
                if status == .current {
                    ProgressView()
                }
            }
            .accessibilityHidden(true)
            Text(Self.title(step), bundle: .onsarj)
                .font(status == .current ? Typography.bodyStrong : Typography.body)
                .foregroundStyle(status == .pending ? Theme.textDisabled : Theme.textPrimary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Self.value(status).map { Text($0, bundle: .onsarj) } ?? Text(verbatim: ""))
    }

    private static func title(_ step: RoutePlanStage) -> LocalizedStringKey {
        switch step {
        case .queued, .routing: "routePlanning.stage.routing"
        case .optimizing: "routePlanning.stage.optimizing"
        case .verifying: "routePlanning.stage.verifying"
        }
    }

    private static func value(_ status: Status) -> LocalizedStringKey? {
        switch status {
        case .done: "routePlanning.stage.done"
        case .current: "routePlanning.stage.current"
        case .pending: nil
        }
    }
}
