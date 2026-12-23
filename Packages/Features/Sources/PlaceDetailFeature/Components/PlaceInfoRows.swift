import DesignSystem
import OnsarjDomain
import SwiftUI

/// Yerin bilgi satırları: puan, çalışma saatleri, adres, telefon ve web sitesi. Verisi olmayan satır çizilmez. Telefon
/// ve web sitesi dokunulunca sistemin uygulamasıyla açılır.
struct PlaceInfoRows: View {
    let details: PlaceDetails
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            if let rating = details.rating {
                Label {
                    Text(verbatim: PlaceDetailText.rating(rating, locale: locale))
                        .font(Typography.numericEmphasis)
                } icon: {
                    AppIcon.rating
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    PlaceDetailText.format(
                        "placeDetail.rating.accessibility", PlaceDetailText.rating(rating, locale: locale)))
            }
            if let hours = details.hours {
                PlaceHoursView(hours: hours)
            }
            if let address = details.address {
                Label {
                    Text(verbatim: address)
                } icon: {
                    AppIcon.address
                }
            }
            if let phone = details.phone, let url = URL(string: "tel:\(phone)") {
                link(url, icon: .phone, text: phone, identifier: "placeDetail.phone")
            }
            if let website = details.website {
                link(
                    website, icon: .website, text: PlaceDetailText.host(of: website),
                    identifier: "placeDetail.website")
            }
        }
        .font(Typography.body)
        .foregroundStyle(Theme.textPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func link(_ url: URL, icon: AppIcon, text: String, identifier: String) -> some View {
        Link(destination: url) {
            Label {
                Text(verbatim: text).underline()
            } icon: {
                icon
            }
            .frame(minHeight: Spacing.minTapTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .foregroundStyle(Theme.textPrimary)
        .accessibilityIdentifier(identifier)
    }
}

/// Çalışma saatleri: sunucunun bildirdiği şu anki durum ve haftalık liste; liste çözümlenemediyse kaynaktaki metin.
/// Saatlerin kaynağı altta küçük yazıyla gösterilir.
struct PlaceHoursView: View {
    let hours: PlaceHours
    @Environment(\.locale) private var locale

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                if let status = PlaceDetailText.status(hours) {
                    Text(verbatim: status)
                        .font(Typography.bodyStrong)
                        .foregroundStyle(statusColor)
                }
                if let weekly = hours.weekly, !hours.isAlwaysOpen {
                    ForEach(weekly, id: \.day) { day in
                        HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
                            Text(verbatim: PlaceDetailText.dayName(day.day, locale: locale))
                            Spacer(minLength: Spacing.sm)
                            Text(verbatim: PlaceDetailText.intervals(day.intervals, locale: locale))
                                .font(Typography.numeric)
                                .multilineTextAlignment(.trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                } else if !hours.isAlwaysOpen {
                    Text(verbatim: hours.text)
                }
                if let attribution = hours.attribution {
                    Text(verbatim: attribution)
                        .font(Typography.captionSmall)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        } icon: {
            AppIcon.time
        }
    }

    private var statusColor: Color {
        hours.isAlwaysOpen || hours.isOpenNow == true ? Theme.availabilityAvailable : Theme.availabilityUnavailable
    }
}

/// Kaynak atıfları (lisans şartı): her biri, adresi varsa dokunulunca açılan küçük yazı.
struct PlaceAttributions: View {
    let attributions: [PlaceAttribution]

    var body: some View {
        if !attributions.isEmpty {
            WrappingHStack(spacing: Spacing.sm) {
                ForEach(attributions, id: \.self) { attribution in
                    if let url = attribution.url {
                        Link(destination: url) { Text(verbatim: attribution.text).underline() }
                    } else {
                        Text(verbatim: attribution.text)
                    }
                }
            }
            .font(Typography.captionSmall)
            .foregroundStyle(Theme.textSecondary)
            .accessibilityIdentifier("placeDetail.attributions")
        }
    }
}
