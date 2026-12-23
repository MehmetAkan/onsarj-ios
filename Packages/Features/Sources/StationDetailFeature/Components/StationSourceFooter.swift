import DesignSystem
import OnsarjDomain
import SwiftUI

/// Sayfanın altındaki küçük ikincil metin: kaynak atfı, işletmeci ve son doğrulama tarihi. Verisi olmayan satır
/// çizilmez; hiçbiri yoksa alan boş kalır.
struct StationSourceFooter: View {
    let detail: StationDetail
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            if let attribution = detail.attribution {
                Text(verbatim: attribution)
            }
            if let operatorName = detail.operatorName {
                Text(StationDetailText.format("stationDetail.operator", operatorName))
            }
            if let verified = detail.lastVerifiedAt {
                Text(
                    StationDetailText.format(
                        "stationDetail.lastVerified",
                        verified.formatted(.dateTime.day().month(.abbreviated).year().locale(locale))))
            }
        }
        .font(Typography.caption)
        .foregroundStyle(Theme.textSecondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
