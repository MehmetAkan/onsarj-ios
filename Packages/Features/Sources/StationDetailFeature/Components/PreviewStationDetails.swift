#if DEBUG
import Foundation
import OnsarjDomain

/// Önizleme verisi: zengin detay (backend'in henüz vermediği bölümler dahil), kısıtlı erişim, ağsız ve bilgisiz,
/// yükleniyor ve hata halleri. Değerler örnektir.
enum PreviewStationDetails {
    enum Content {
        case rich
        case restricted
        case bare
        case loading
        case failure
    }

    static let station = Station(
        id: Station.ID("preview"),
        name: "Kepez Moda Düğün Salonu",
        network: ChargingNetwork(id: ChargingNetwork.ID("preview-trugo"), name: "Trugo"),
        coordinate: GeoCoordinate(latitude: 36.94, longitude: 30.71),
        availability: .available
    )

    static func detail(_ content: Content) -> StationDetail {
        switch content {
        case .restricted: restricted
        case .bare: bare
        case .rich, .loading, .failure: rich
        }
    }

    private static let istanbul = TimeZone(identifier: "Europe/Istanbul") ?? .current

    private static func units(
        _ availability: StationAvailability, count: Int, _ type: ConnectorType, _ power: Double?
    ) -> [StationUnit] {
        Array(
            repeating: StationUnit(
                availability: availability, connectors: [StationUnit.Connector(type: type, maxPowerKw: power)]),
            count: count)
    }

    private static var rich: StationDetail {
        StationDetail(
            station: station, address: "2571. Sokak 4/2, Kepez", city: "Antalya", access: .public,
            operatorName: "Örnek Enerji A.Ş.", greenEnergy: true, maxPowerKw: 160,
            units: units(.available, count: 3, .ccs2, 160) + units(.unavailable, count: 1, .ccs2, 160),
            rating: RatingSummary(average: 4.6, count: 23), myRating: nil, isFavorite: false,
            attribution: "Veri: Örnek Açık Veri Kaynağı", lastVerifiedAt: Date().addingTimeInterval(-2 * 86_400),
            openingHours: OpeningHours(schedule: .alwaysOpen, timeZone: istanbul),
            lastSuccessfulChargeAt: Date().addingTimeInterval(-26 * 3_600),
            lastChargedAt: Date().addingTimeInterval(-1_800),
            recentReports: RecentStationReports(
                lastReportedAt: Date().addingTimeInterval(-3 * 3_600), kinds: [.outOfService, .accessProblem],
                reporterCount: 3, resolvedAt: nil),
            tariffs: [
                Tariff(
                    name: "Doğrudan ödeme", paymentMethods: [.contactless, .card],
                    pricePerKwh: Decimal(string: "14.98"), pricePerMinute: nil, currencyCode: "TRY")
            ],
            amenities: [.food, .cafe])
    }

    private static var restricted: StationDetail {
        StationDetail(
            station: station, address: "Kaleiçi Katlı Otoparkı, Muratpaşa", city: "Antalya", access: .restricted,
            operatorName: nil, greenEnergy: nil, maxPowerKw: 60,
            units: units(.available, count: 1, .ccs2, 60) + units(.unavailable, count: 1, .ccs2, 60)
                + units(.unknown, count: 4, .type2, 22),
            rating: nil, myRating: nil, isFavorite: false, attribution: nil,
            lastVerifiedAt: Date().addingTimeInterval(-9 * 86_400))
    }

    /// Ağı, adresi, erişimi ve canlı verisi olmayan istasyon: başlıkta yalnızca adı, gri "2 ünite".
    private static var bare: StationDetail {
        StationDetail(
            station: Station(
                id: station.id, name: "Işıklar Otoparkı", network: nil, coordinate: station.coordinate,
                availability: .unknown),
            address: nil, city: nil, access: .unknown, operatorName: nil, greenEnergy: nil, maxPowerKw: nil,
            units: units(.unknown, count: 2, .type2, nil), rating: nil, myRating: nil, isFavorite: false,
            attribution: nil, lastVerifiedAt: nil)
    }
}

/// Önizleme deposu: yükleniyor halinde hiç dönmez, hata halinde hata fırlatır.
struct PreviewStationRepository: StationRepository {
    let content: PreviewStationDetails.Content
    var list: PreviewStationList.Content = .full

    func stationMap(in box: GeoBoundingBox, zoom: Double) async throws -> StationMapContent { .stations([]) }

    func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] {
        switch list {
        case .full: await PreviewStationList.items
        case .empty: []
        case .failure: throw StationRepositoryError.stationNotFound
        case .loading:
            try await Task.sleep(for: .seconds(3_600))
            throw CancellationError()
        }
    }

    func stationDetail(_ id: Station.ID) async throws -> StationDetail {
        switch content {
        case .loading:
            try await Task.sleep(for: .seconds(3_600))
            throw CancellationError()
        case .failure:
            throw StationRepositoryError.stationNotFound
        case .rich, .restricted, .bare:
            return PreviewStationDetails.detail(content)
        }
    }
}
#endif
