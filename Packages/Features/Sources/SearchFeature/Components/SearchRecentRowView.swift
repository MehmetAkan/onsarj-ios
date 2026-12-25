import DesignSystem
import Localization
import OnsarjCore
import OnsarjDomain
import SwiftUI

/// "Son arananlar" satırı: solda istasyonda ağın logosu, yerde iğne; üstte ad, altında soluk özet: istasyonda hız
/// şimşekleri, ardından uzaklık • adres.
///
/// Uzaklık kuş uçuşudur ve yalnızca kayıtta konum ve kullanıcının konumu varsa yazılır; eksik parça atlanır.
struct SearchRecentRowView: View {
    let entry: SearchHistoryEntry
    /// Kullanıcının konumu; bilinmiyorsa uzaklık yazılmaz.
    let origin: GeoCoordinate?
    var isResolving = false

    @Environment(\.locale) private var locale
    /// İğnenin sütunu: ağ logosuyla aynı genişlikte, adlar hizalı kalır.
    @ScaledMetric(relativeTo: .title3) private var iconColumn = Spacing.xxl

    var body: some View {
        HStack(spacing: Spacing.md) {
            icon
            VStack(alignment: .leading, spacing: Spacing.xs / 2) {
                Text(verbatim: name)
                    .font(Typography.body)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                summary
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if isResolving {
                ProgressView()
            }
        }
        .padding(.vertical, Spacing.md)
        .frame(minHeight: Spacing.minTapTarget)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private var icon: some View {
        switch entry.target {
        case .station:
            NetworkLogo(url: entry.logoURL, background: Theme.backgroundSheet)
        case .place:
            AppIcon.place
                .font(Typography.sectionTitle)
                .foregroundStyle(Theme.textPrimary)
                .frame(width: iconColumn, height: iconColumn)
        }
    }

    @ViewBuilder private var summary: some View {
        let parts = summaryParts
        if speed != nil || !parts.isEmpty {
            HStack(spacing: Spacing.xs) {
                if let speed {
                    HStack(spacing: 0) {
                        ForEach(0..<speed.boltCount, id: \.self) { _ in AppIcon.charger }
                    }
                    .foregroundStyle(Theme.textSecondaryStrong)
                    .accessibilityHidden(true)
                    if !parts.isEmpty { separator }
                }
                Text(verbatim: parts.joined(separator: " • "))
                    .lineLimit(1)
            }
            .font(Typography.secondary)
            .foregroundStyle(Theme.textSecondary)
        }
    }

    private var separator: some View {
        Text(verbatim: "•")
    }

    private var speed: ChargingSpeed? {
        entry.maxPowerKw.map(ChargingSpeed.init(powerKw:))
    }

    /// Uzaklık ve adres; adres yoksa ağın adı.
    private var summaryParts: [String] {
        var parts: [String] = []
        if let origin, let coordinate = entry.coordinate {
            let km = GeoDistance.kilometers(from: origin, to: coordinate)
            parts.append(TravelFormat.nearbyDistance(km: km, locale: locale))
        }
        if let detail = entry.address ?? entry.subtitle {
            parts.append(detail)
        }
        return parts
    }

    /// İstasyonda kayıttaki başlık "Ağ • İstasyon" biçimindeyse ağ, logodan anlaşıldığı için başlıktan çıkarılır.
    private var name: String {
        guard case .station = entry.target, let network = entry.subtitle else { return entry.title }
        let prefix = "\(network) • "
        return entry.title.hasPrefix(prefix) ? String(entry.title.dropFirst(prefix.count)) : entry.title
    }
}
