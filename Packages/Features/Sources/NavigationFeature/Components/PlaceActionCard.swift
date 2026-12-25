import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Navigasyon sürerken menüden seçilen yerin kartı: üstte yerin bilgisi (ad, adres), altında eylemler ("Uğra",
/// "Buraya", "Vazgeç"). "Buraya" yalnızca sunulabiliyorsa görünür; "Uğra" ile yan yana sığmazsa alt alta dizilir.
/// Yeni plan hesaplanırken eylemlerin yerinde bekleme görünür. "Uğra" ya da "Buraya"da sunucu bataryayı tahmin
/// edemezse kart bataryayı sorar (ana sayfadaki çubukla); sürücü aynı düğmelerle isteği bu değerle yineler.
///
/// Bilgi bölümünde rota varken yerin rotadaki yeri yazar: "12 km ileride · Sağda" ya da rotadan uzaksa "Rotadan
/// 1,2 km uzakta"; geride kaldıysa "Geride kaldı". Yan yalnızca geometridir, girilebilirlik iddiası taşımaz. Yer
/// navigasyondaki bir aramanın sonucuysa altında puanı ve açık/kapalı bilgisi durur (gelene kadar boş kalır).
/// Ara nokta sınırı doluysa "Uğra" pasiftir ve nedeni yazılır.
struct PlaceActionCard: View {
    let preview: PlacePreview
    /// Yerin rotadaki yeri; rota yoksa `nil`.
    let routeInfo: PlaceRouteInfo?
    /// Puan ve açık/kapalı; arama sonucu değilse `nil`.
    let summary: RoutePlaceSearch.Details?
    let canAddStop: Bool
    let onAddStop: () -> Void
    /// "Buraya"; `nil` ise düğme gösterilmez.
    let onGoHere: (() -> Void)?
    /// Sorulan bataryayı çubuktan ayarla.
    let onSetBattery: (Int) -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            details
            if preview.isPlanning {
                planning
            } else if let percent = preview.batteryPercent {
                batteryQuestion(percent)
            } else {
                actions
            }
        }
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.sheet))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("navigation.place")
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(preview.point.displayName ?? "")
                .font(Typography.sectionTitle)
                .foregroundStyle(Theme.textPrimary)
            if let subtitle = preview.point.subtitle {
                Text(subtitle)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            if let routeInfo {
                Text(PlaceCardText.route(routeInfo))
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityIdentifier("navigation.place.route")
            }
            if case .loaded(let summary)? = summary {
                PlaceSummaryRow(summary: summary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var actions: some View {
        if !canAddStop {
            Text("navigation.place.stopsFull", bundle: .onsarj)
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
        }
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.md) { planButtons }
            VStack(spacing: Spacing.md) { planButtons }
        }
        SecondaryButton("common.cancel", bundle: .onsarj, action: onCancel)
            .accessibilityIdentifier("navigation.place.cancel")
    }

    @ViewBuilder
    private var planButtons: some View {
        PrimaryButton("navigation.place.addStop", bundle: .onsarj, action: onAddStop)
            .disabled(!canAddStop)
            .accessibilityIdentifier("navigation.place.addStop")
        if let onGoHere {
            PrimaryButton("navigation.place.goHere", bundle: .onsarj, action: onGoHere)
                .accessibilityIdentifier("navigation.place.goHere")
        }
    }

    @ViewBuilder
    private func batteryQuestion(_ percent: Int) -> some View {
        Text("navigation.place.batteryQuestion", bundle: .onsarj)
            .font(Typography.secondary)
            .foregroundStyle(Theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        BatteryPicker(percent: percent, onSet: onSetBattery)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.md) { planButtons }
            VStack(spacing: Spacing.md) { planButtons }
        }
        SecondaryButton("common.cancel", bundle: .onsarj, action: onCancel)
            .accessibilityIdentifier("navigation.place.cancel")
    }

    private var planning: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack(spacing: Spacing.md) {
                ProgressView()
                Text("navigation.place.planning", bundle: .onsarj)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("navigation.place.planning")
            SecondaryButton("common.cancel", bundle: .onsarj, action: onCancel)
                .accessibilityIdentifier("navigation.place.cancel")
        }
    }
}
