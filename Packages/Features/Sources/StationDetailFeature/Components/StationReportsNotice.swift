import DesignSystem
import OnsarjDomain
import SwiftUI

/// Son 7 gündeki sorun bildirimlerinin özeti (backend en az iki kullanıcı bildirmedikçe göndermez).
///
/// Çözülmemiş bildirim varsa uyarı renginde: "Son 7 günde 3 kişi sorun bildirdi", altında türler ve son bildirim
/// ("Cihaz çalışmıyor ve Erişim sorunu · Son bildirim: bugün"). Hepsi çözüldüyse sakin bir satır:
/// "Bildirilen sorunlar giderildi: bugün".
struct StationReportsNotice: View {
    let reports: RecentStationReports
    let now: Date
    @Environment(\.locale) private var locale

    var body: some View {
        Group {
            if let resolved = reports.resolvedAt {
                Label {
                    Text(StationDetailText.format("stationDetail.reports.resolved", coarse(resolved)))
                } icon: {
                    AppIcon.checkmark
                }
                .foregroundStyle(Theme.textPrimary)
            } else {
                open
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("stationDetail.reports")
    }

    private var open: some View {
        Label {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(StationDetailText.format("stationDetail.reports.title", reports.reporterCount))
                    .font(Typography.bodyStrong)
                Text(verbatim: detail)
                    .font(Typography.secondary)
            }
        } icon: {
            AppIcon.warning
        }
        .foregroundStyle(Theme.onCautionSubtle)
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.cautionSubtle, in: RoundedRectangle(cornerRadius: Radius.field))
    }

    private func coarse(_ date: Date) -> String {
        StationDetailText.coarse(date, now: now, locale: locale)
    }

    /// "Cihaz çalışmıyor ve Erişim sorunu · Son bildirim: bugün"
    private var detail: String {
        let kinds = reports.kinds.map(StationDetailText.reportKind).formatted(.list(type: .and).locale(locale))
        let last = StationDetailText.format("stationDetail.reports.last", coarse(reports.lastReportedAt))
        return "\(kinds) · \(last)"
    }
}
