import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Navigasyon sürerken menüden seçilen yerin kartı: üstte yerin bilgisi (ad, adres), altında eylemler ("Uğra",
/// "Buraya", "Vazgeç"). "Buraya" yalnızca sunulabiliyorsa görünür; "Uğra" ile yan yana sığmazsa alt alta dizilir.
/// Yeni plan hesaplanırken eylemlerin yerinde bekleme görünür.
///
/// Bilgi ve eylem bölümleri ayrıdır: yerin ayrıntıları (fotoğraf, puan, yorum) ileride bilgi bölümüne eklenir,
/// eylemler değişmez. Ara nokta sınırı doluysa "Uğra" pasiftir ve nedeni yazılır.
struct PlaceActionCard: View {
    let preview: PlacePreview
    let canAddStop: Bool
    let onAddStop: () -> Void
    /// "Buraya"; `nil` ise düğme gösterilmez.
    let onGoHere: (() -> Void)?
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            details
            if preview.isPlanning {
                planning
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
