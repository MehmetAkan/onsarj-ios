import DesignSystem
import OnsarjDomain
import SwiftUI

/// Bilgi kartı: çalışma durumu, erişim rozeti, son başarılı şarj, kopyalanabilen adres ve yenilenebilir enerji.
/// Verisi olmayan satır çizilmez; hiçbiri yoksa kart da çizilmez (`hasContent`).
struct StationInfoCard: View {
    let detail: StationDetail
    let now: Date
    /// Adresi panoya yazar.
    let onCopyAddress: (String) -> Void
    @Environment(\.locale) private var locale

    /// Kartta en az bir satır var mı.
    static func hasContent(_ detail: StationDetail) -> Bool {
        detail.openingHours != nil || detail.access != .unknown || detail.lastSuccessfulChargeAt != nil
            || detail.fullAddress != nil || detail.greenEnergy == true
    }

    var body: some View {
        DetailCard {
            if let hours = detail.openingHours {
                openingStatus(hours)
            }
            accessBadge
            if let lastCharge = detail.lastSuccessfulChargeAt {
                Label {
                    Text(
                        StationDetailText.format(
                            "stationDetail.lastCharge", StationDetailText.relative(lastCharge, now: now, locale: locale)
                        ))
                } icon: {
                    AppIcon.time
                }
                .foregroundStyle(Theme.textPrimary)
            }
            if let address = detail.fullAddress {
                addressRow(address)
            }
            if detail.greenEnergy == true {
                Label {
                    Text(StationDetailText.localized("stationDetail.greenEnergy"))
                } icon: {
                    AppIcon.greenEnergy
                }
                .foregroundStyle(Theme.textPrimary)
            }
        }
        .font(Typography.body)
    }

    private func openingStatus(_ hours: OpeningHours) -> some View {
        let status = hours.status(at: now)
        return Text(StationDetailText.openingStatus(status, in: hours, now: now, locale: locale))
            .font(Typography.bodyStrong)
            .foregroundStyle(status.isOpen ? Theme.availabilityAvailable : Theme.availabilityUnavailable)
    }

    @ViewBuilder
    private var accessBadge: some View {
        switch detail.access {
        case .public:
            badge(
                Text(StationDetailText.localized("stationDetail.access.public")), icon: .checkmark,
                background: Theme.positiveSubtle, foreground: Theme.onPositiveSubtle)
        case .restricted:
            badge(
                Text(StationDetailText.localized("stationDetail.access.restricted")), icon: .warning,
                background: Theme.cautionSubtle, foreground: Theme.onCautionSubtle)
        case .unknown:
            EmptyView()
        }
    }

    private func badge(_ text: Text, icon: AppIcon, background: Color, foreground: Color) -> some View {
        Label(title: { text }, icon: { icon })
            .foregroundStyle(foreground)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: RoundedRectangle(cornerRadius: Radius.field))
    }

    private func addressRow(_ address: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
            Label(title: { Text(verbatim: address) }, icon: { AppIcon.address })
                .foregroundStyle(Theme.textPrimary)
                .textSelection(.enabled)
            Spacer(minLength: Spacing.sm)
            CopyButton(
                Text(StationDetailText.localized("stationDetail.copyAddress")),
                copiedLabel: Text(StationDetailText.localized("stationDetail.addressCopied")),
                onCopy: { onCopyAddress(address) }
            )
        }
    }
}
