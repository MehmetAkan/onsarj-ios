import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Şarjdan sonra alt şeritte duran "Cihaz sorunsuz çalıştı mı?" kartı (`ChargeFeedbackPrompt`).
///
/// İlk adımda başlık, altında istasyonun adı, sağ üstte kartı kapatan "×" ("Geç"; istek gönderilmez) ve iki düğme:
/// "Evet" ve "Sorun vardı". "Sorun vardı"dan sonra başlık "Ne sorun vardı?" olur ve sorun türleri tam genişlikte
/// düğmeler olarak sıralanır; birine dokunmak yanıtı gönderir.
struct ChargeFeedbackCard: View {
    let question: ChargeFeedbackPrompt.Question
    let onOK: () -> Void
    let onProblem: () -> Void
    let onKind: (StationReportKind) -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            header
            switch question.step {
            case .question:
                HStack(spacing: Spacing.sm) {
                    SecondaryButton("navigation.chargeFeedback.problem", bundle: .onsarj, action: onProblem)
                        .accessibilityIdentifier("navigation.chargeFeedback.problem")
                    PrimaryButton("navigation.chargeFeedback.ok", bundle: .onsarj, action: onOK)
                        .accessibilityIdentifier("navigation.chargeFeedback.ok")
                }
            case .problemKinds:
                VStack(spacing: Spacing.sm) {
                    ForEach(ChargeFeedbackPrompt.problemKinds, id: \.self) { kind in
                        SecondaryButton(
                            LocalizedStringKey("stationReport.kind." + kind.rawValue), bundle: .onsarj
                        ) {
                            onKind(kind)
                        }
                        .accessibilityIdentifier("navigation.chargeFeedback.kind.\(kind.rawValue)")
                    }
                }
            }
        }
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: shape)
        .overlay(shape.strokeBorder(Theme.borderSubtle))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("navigation.chargeFeedback")
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(titleKey, bundle: .onsarj)
                    .font(Typography.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(verbatim: question.stationName)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            CircleIconButton(
                icon: .close, accessibilityLabel: Text("navigation.chargeFeedback.dismiss", bundle: .onsarj),
                size: .compact, action: onDismiss
            )
            .accessibilityIdentifier("navigation.chargeFeedback.dismiss")
        }
    }

    private var titleKey: LocalizedStringKey {
        question.step == .question ? "navigation.chargeFeedback.title" : "navigation.chargeFeedback.problemTitle"
    }
}

#if DEBUG
#Preview("Şarj sonucu") {
    VStack(spacing: Spacing.lg) {
        ChargeFeedbackCard(
            question: .init(station: Station.ID("st_001"), stationName: "Örnek İstasyon", step: .question),
            onOK: {}, onProblem: {}, onKind: { _ in }, onDismiss: {})
        ChargeFeedbackCard(
            question: .init(station: Station.ID("st_001"), stationName: "Örnek İstasyon", step: .problemKinds),
            onOK: {}, onProblem: {}, onKind: { _ in }, onDismiss: {})
    }
    .padding(Spacing.screenMargin)
    .background(Theme.backgroundPrimary)
}
#endif
