import DesignSystem
import OnsarjDomain
import SwiftUI

/// Alternatif gösterilemeyen hallerde mevcut durak kartının yanındaki tek kart: yüklenirken iskelet; hata halinde
/// "Alternatifler yüklenemedi" ve "Tekrar dene"; hiç alternatif yoksa açıklama; süzgeçlerle boşsa "Bu süzgeçlerle
/// istasyon yok" ve "Süzgeçleri temizle".
struct StopEditMessageCard: View {
    let message: StopEditModel.Message
    let onRetry: () -> Void
    let onClearFilters: () -> Void

    var body: some View {
        switch message {
        case .loading:
            StopAlternativeCard(alternative: StopEditPlaceholder.alternative, number: 1, count: 1) {}
                .redacted(reason: .placeholder)
                .disabled(true)
                .accessibilityHidden(true)
        case .failed:
            content("routePlanning.editStop.loadFailed", action: "common.retry", perform: onRetry)
        case .empty:
            content("routePlanning.editStop.empty", action: nil, perform: {})
        case .filteredEmpty:
            content(
                "routePlanning.editStop.emptyFiltered", action: "routePlanning.editStop.clearFilters",
                perform: onClearFilters)
        }
    }

    private func content(
        _ key: LocalizedStringKey, action: LocalizedStringKey?, perform: @escaping () -> Void
    ) -> some View {
        VStack(spacing: Spacing.md) {
            Text(key, bundle: .onsarj)
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            if let action {
                PrimaryButton(action, bundle: .onsarj, action: perform)
            }
        }
        .stopEditCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("routePlanning.editStop.message")
    }
}

/// Yükleniyor halinde kart iskeletini çizen örnek alternatif. Gösterilmez: `.redacted(reason: .placeholder)` ile
/// yalnızca biçimi görünür.
enum StopEditPlaceholder {
    static let alternative = StopAlternative(
        station: Station(
            id: Station.ID("placeholder"), name: "Placeholder Station",
            network: ChargingNetwork(id: ChargingNetwork.ID("placeholder"), name: "Network", logoURL: nil),
            coordinate: GeoCoordinate(latitude: 0, longitude: 0), availability: .unknown),
        maxPowerKw: 150, availableCount: 2, totalCount: 4, amenities: [.food, .cafe], rating: nil,
        tripDeltaMinutes: 4, detourMinutes: 2, roadSide: .sameSide, positionHint: .later, arrivalPercent: 20)
}
