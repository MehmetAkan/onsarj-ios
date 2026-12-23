import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Sürücüden güncel bataryayı isteyen kart: duraktan düğmeye basmadan ayrılınca ya da durak atlandıktan sonra sunucu
/// tahmin edemeyince. Navigasyon sürerken alt şeritte durur.
///
/// Üstte başlık ve kısa açıklama, sağ üstte kartı kapatan "×" ("Geç" / "Vazgeç"). Yüzde ve çubuk ana sayfadaki araç
/// kartıyla aynıdır (`BatteryPicker`): sürücü alıştığı hareketle ayarlar. En altta tek ana düğme.
struct BatteryCheckCard: View {
    let check: BatteryCheck
    /// Yüzdeyi çubuktan ayarla; aralık dışı değeri model sınıra çeker.
    let onSet: (Int) -> Void
    let onConfirm: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            header
            BatteryPicker(percent: check.percent, onSet: onSet)
            PrimaryButton(confirmKey, bundle: .onsarj, action: onConfirm)
                .accessibilityIdentifier("navigation.batteryCheck.confirm")
        }
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: shape)
        .overlay(shape.strokeBorder(Theme.borderSubtle))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("navigation.batteryCheck")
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
                Text(detailKey, bundle: .onsarj)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            CircleIconButton(
                icon: .close, accessibilityLabel: Text(dismissKey, bundle: .onsarj), size: .compact,
                action: onDismiss
            )
            .accessibilityIdentifier("navigation.batteryCheck.dismiss")
        }
    }

    private var titleKey: LocalizedStringKey {
        check.reason == .departed ? "navigation.batteryCheck.departed.title" : "navigation.batteryCheck.estimate.title"
    }

    private var detailKey: LocalizedStringKey {
        check.reason == .departed
            ? "navigation.batteryCheck.departed.detail" : "navigation.batteryCheck.estimate.detail"
    }

    private var confirmKey: LocalizedStringKey {
        check.reason == .departed ? "navigation.batteryCheck.save" : "navigation.batteryCheck.plan"
    }

    private var dismissKey: LocalizedStringKey {
        check.reason == .departed ? "navigation.batteryCheck.skip" : "common.cancel"
    }
}
