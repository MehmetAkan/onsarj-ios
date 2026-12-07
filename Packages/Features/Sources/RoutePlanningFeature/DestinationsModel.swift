import CoreLocation
import Foundation
import MapEngine
import Observation
import OnsarjDomain

/// Hedefler ekranının durumu: kullanıcının konumu, ön rota (tahmini rota) ve haritaya verilecek önizleme.
///
/// Taslak (`RouteDraft`) modelde değil uygulama katmanındadır; ekran her değişikliği `draftDidChange(_:)` ile
/// bildirir. Model ön rotayı `debounce` kadar bekleyip ister: art arda değişikliklerde yalnızca sonuncusu istenir,
/// yeni değişiklik bekleyen veya süren isteği iptal eder. İstek sürerken önceki ön rota (haritadaki çizgi) kalır.
///
/// **Konum yoksa** (izin yok veya konum henüz bilinmiyor) ve taslakta "Benim konumum" varsa ön rota istenmez,
/// çizgi kalkar ve Plan pasiftir. İstek başarısız olursa çizgi kalkar; ekran hata göstermez (ön rota yalnızca
/// önizlemedir).
@MainActor
@Observable
final class DestinationsModel {
    /// Ön rota isteğinden önceki bekleme.
    static let defaultDebounce: Duration = .milliseconds(300)
    /// Ön rotanın yeniden istenmesi için kullanıcının konumunun değişmesi gereken en küçük uzaklık (km). Konum her
    /// saniye güncellenir; her küçük değişiklikte istek atılmaz.
    static let locationRefreshDistanceKm: Double = 1

    /// Kullanıcının bilinen son konumu; `nil` ise konum alınamadı.
    private(set) var currentLocation: GeoCoordinate?
    /// Son alınan ön rota.
    private(set) var estimate: RouteEstimate?
    /// Son bildirilen taslak.
    private(set) var draft: RouteDraft?

    @ObservationIgnored private let estimator: any RouteEstimating
    @ObservationIgnored private let locationUpdates: @MainActor () -> AsyncStream<CLLocation>
    @ObservationIgnored private let debounce: Duration
    @ObservationIgnored private let estimateLabel: String
    @ObservationIgnored private var request: Task<Void, Never>?

    /// - Parameters:
    ///   - estimator: Ön rotanın kaynağı.
    ///   - locationUpdates: Kullanıcının konum akışı.
    ///   - estimateLabel: Haritadaki çizginin etiketi ("Tahmini rota").
    ///   - debounce: Ön rota isteğinden önceki bekleme.
    init(
        estimator: any RouteEstimating,
        locationUpdates: @escaping @MainActor () -> AsyncStream<CLLocation>,
        estimateLabel: String,
        debounce: Duration = defaultDebounce
    ) {
        self.estimator = estimator
        self.locationUpdates = locationUpdates
        self.estimateLabel = estimateLabel
        self.debounce = debounce
    }

    /// Plan istenebilir mi: taslakta "Benim konumum" varsa konum bilinmeli.
    var canPlan: Bool {
        guard let draft else { return false }
        return !draft.containsCurrentLocation || currentLocation != nil
    }

    /// Satırlarda kaldır (X) düğmesi görünür mü: üç ve daha çok noktada. İki noktada kaldırılacak nokta yoktur.
    var showsRemoveButtons: Bool {
        draft?.canRemovePoints ?? false
    }

    /// Taslak değişti (ekleme, kaldırma, sıralama, ters çevirme, değiştirme).
    func draftDidChange(_ draft: RouteDraft) {
        guard draft != self.draft else { return }
        self.draft = draft
        requestEstimate()
    }

    /// Kullanıcının konumunu dinler; ekran açık kaldıkça çalışır.
    func observeLocation() async {
        for await location in locationUpdates() {
            locationDidChange(
                GeoCoordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude))
        }
    }

    func locationDidChange(_ location: GeoCoordinate) {
        if let currentLocation,
            GeoDistance.kilometers(from: currentLocation, to: location) < Self.locationRefreshDistanceKm
        {
            return
        }
        currentLocation = location
        if draft?.containsCurrentLocation == true {
            requestEstimate()
        }
    }

    /// Bekleyen veya süren isteği iptal eder, yenisini bekleyerek başlatır. Koordinatlar çözülemiyorsa (konum yok)
    /// istek atılmaz ve çizgi kalkar.
    private func requestEstimate() {
        request?.cancel()
        guard let coordinates = resolvedCoordinates() else {
            request = nil
            estimate = nil
            return
        }
        request = Task { [estimator, debounce] in
            do {
                try await Task.sleep(for: debounce)
                let estimate = try await estimator.estimate(coordinates)
                try Task.checkCancellation()
                self.estimate = estimate
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                self.estimate = nil
            }
        }
    }

    /// Taslağın koordinatları; "Benim konumum" konumla çözülür. Konum bilinmiyorsa `nil`.
    private func resolvedCoordinates() -> [GeoCoordinate]? {
        guard let draft else { return nil }
        let coordinates = draft.points.compactMap { $0.coordinate(currentLocation: currentLocation) }
        return coordinates.count == draft.points.count ? coordinates : nil
    }

    /// Haritaya verilecek önizleme: ön rota çizgisi ve nokta işaretleri. Başlangıç "Benim konumum" ise işaret
    /// konulmaz; haritada konum noktası zaten vardır.
    var preview: MapRoutePreview? {
        guard let draft else { return nil }
        let lastIndex = draft.points.count - 1
        let markers = draft.points.enumerated()
            .compactMap { index, point -> MapRoutePreview.Marker? in
                if index == 0, point.isCurrentLocation { return nil }
                guard let coordinate = point.coordinate(currentLocation: currentLocation) else { return nil }
                let kind: MapRoutePreview.Marker.Kind =
                    switch index {
                    case 0: .origin
                    case lastIndex: .destination
                    default: .stop
                    }
                return MapRoutePreview.Marker(coordinate: coordinate, kind: kind)
            }
        let geometry = estimate?.geometry ?? []
        return MapRoutePreview(geometry: geometry, markers: markers, label: geometry.isEmpty ? nil : estimateLabel)
    }
}
