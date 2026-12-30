import DesignSystem
import OnsarjDomain
import SwiftUI

/// Bilgi kartı: çalışma durumu, erişim rozeti, son sorun bildirimleri, son şarj, kopyalanabilen adres ve yenilenebilir
/// enerji. Verisi olmayan satır çizilmez; hiçbiri yoksa kart da çizilmez (`hasContent`).
///
/// Son şarj saatleri saat başına yuvarlıdır, dakika yazılmaz (`StationDetailText.coarse`). "Son başarılı şarj"
/// sürücünün sorunsuz bildirdiği şarjdır; ondan daha yeni bir şarj varsa "Son şarj" da gösterilir.
struct StationInfoCard: View {
    let detail: StationDetail
    let now: Date
    /// Adresi panoya yazar.
    let onCopyAddress: (String) -> Void
    @Environment(\.locale) private var locale

    /// Kartta en az bir satır var mı.
    static func hasContent(_ detail: StationDetail) -> Bool {
        detail.openingHours != nil || detail.access != .unknown || detail.recentReports != nil
            || detail.lastSuccessfulChargeAt != nil || detail.lastChargedAt != nil || detail.fullAddress != nil
            || detail.greenEnergy == true
    }

    var body: some View {
        DetailCard {
            if let hours = detail.openingHours {
                openingStatus(hours)
            }
            accessBadge
            if let reports = detail.recentReports {
                StationReportsNotice(reports: reports, now: now)
            }
            if let successful = detail.lastSuccessfulChargeAt {
                chargeRow("stationDetail.lastCharge", successful)
            }
            if let charged = Self.shownLastCharged(detail) {
                chargeRow("stationDetail.lastCharged", charged)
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

    /// "Son şarj" yalnızca başarılı şarjdan daha yeniyse (ya da başarılı şarj bilinmiyorsa) gösterilir.
    static func shownLastCharged(_ detail: StationDetail) -> Date? {
        guard let charged = detail.lastChargedAt else { return nil }
        guard let successful = detail.lastSuccessfulChargeAt else { return charged }
        return charged > successful ? charged : nil
    }

    private func chargeRow(_ key: String, _ date: Date) -> some View {
        Label {
            Text(StationDetailText.format(key, StationDetailText.coarse(date, now: now, locale: locale)))
        } icon: {
            AppIcon.time
        }
        .foregroundStyle(Theme.textPrimary)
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
            CopyButton(Text(StationDetailText.localized("stationDetail.copyAddress"))) { onCopyAddress(address) }
        }
    }
}
