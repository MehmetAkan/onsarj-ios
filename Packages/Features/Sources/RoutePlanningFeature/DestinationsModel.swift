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
/// **Alternatifler:** kaynak birincil rotayla birlikte en çok iki alternatif verebilir. Kullanıcı haritada birini
/// seçer (`selectEstimate(_:)`); seçili rota "Tahmini rota" çizgisidir, diğerleri seçili rotaya göre fark balonu
/// taşır. Yeni sonuç gelince seçim birincile döner; aynı sonuç yeniden gelirse seçim korunur. Seçim plana aktarılmaz.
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
    /// Son alınan ön rotalar.
    private(set) var estimates: RouteEstimateSet?
    /// Seçili rotanın `estimates.routes` içindeki sırası.
    private(set) var selectedEstimateIndex = 0
    /// Son bildirilen taslak.
    private(set) var draft: RouteDraft?

    @ObservationIgnored private let estimator: any RouteEstimating
    @ObservationIgnored private let locationUpdates: @MainActor () -> AsyncStream<CLLocation>
    @ObservationIgnored private let debounce: Duration
    @ObservationIgnored private let estimateLabel: String
    @ObservationIgnored private let locale: Locale
    @ObservationIgnored private var request: Task<Void, Never>?

    /// - Parameters:
    ///   - estimator: Ön rotanın kaynağı.
    ///   - locationUpdates: Kullanıcının konum akışı.
    ///   - estimateLabel: Haritadaki çizginin etiketi ("Tahmini rota").
    ///   - debounce: Ön rota isteğinden önceki bekleme.
    ///   - locale: Fark ve özet metinlerinin dili.
    init(
        estimator: any RouteEstimating,
        locationUpdates: @escaping @MainActor () -> AsyncStream<CLLocation>,
        estimateLabel: String,
        debounce: Duration = defaultDebounce,
        locale: Locale = .current
    ) {
        self.estimator = estimator
        self.locationUpdates = locationUpdates
        self.estimateLabel = estimateLabel
        self.debounce = debounce
        self.locale = locale
    }

    /// Seçili ön rota.
    var estimate: RouteEstimate? {
        guard let routes = estimates?.routes, routes.indices.contains(selectedEstimateIndex) else { return nil }
        return routes[selectedEstimateIndex]
    }

    /// Seçili rotanın özeti ("4 sa. 52 dk. · 412 km"); rota yoksa `nil`.
    var estimateSummary: String? {
        estimate.map { EstimateFormat.summary(of: $0, locale: locale) }
    }

    /// Haritada bir alternatife dokunuldu.
    func selectEstimate(_ index: Int) {
        guard let routes = estimates?.routes, routes.indices.contains(index) else { return }
        selectedEstimateIndex = index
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

    /// Bekleyen ya da süren tahmin isteğinin bitmesini bekler; istek yoksa hemen döner. Bekleme sırasında yerine
    /// yenisi başlarsa onu da bekler. Testler sabit süre beklemek yerine bunu kullanır: yük altında sabit süre yetmez.
    func waitForPendingEstimate() async {
        var waited: Task<Void, Never>?
        while let current = request, current != waited {
            await current.value
            waited = current
        }
    }

    /// Bekleyen veya süren isteği iptal eder, yenisini bekleyerek başlatır. Koordinatlar çözülemiyorsa (konum yok)
    /// istek atılmaz ve çizgi kalkar.
    private func requestEstimate() {
        request?.cancel()
        guard let coordinates = resolvedCoordinates() else {
            request = nil
            setEstimates(nil)
            return
        }
        request = Task { [estimator, debounce] in
            do {
                try await Task.sleep(for: debounce)
                let estimates = try await estimator.estimate(coordinates)
                try Task.checkCancellation()
                self.setEstimates(estimates)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                self.setEstimates(nil)
            }
        }
    }

    /// Yeni sonuç seçimi birincile döndürür; aynı sonuç seçimi korur.
    private func setEstimates(_ estimates: RouteEstimateSet?) {
        guard estimates != self.estimates else { return }
        self.estimates = estimates
        selectedEstimateIndex = 0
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
        return MapRoutePreview(
            geometry: geometry, markers: markers, label: geometry.isEmpty ? nil : estimateLabel,
            estimates: mapEstimates)
    }

    /// Haritadaki seçilebilir rotalar; tek rota varsa `nil`.
    private var mapEstimates: MapRouteEstimates? {
        guard let routes = estimates?.routes, routes.count > 1, let selected = estimate else { return nil }
        return MapRouteEstimates(
            routes: routes.map { route in
                let difference = EstimateFormat.difference(of: route, from: selected, locale: locale)
                return MapRouteEstimates.Route(
                    geometry: route.geometry, difference: difference,
                    accessibilityLabel: EstimateFormat.alternativeLabel(difference, locale: locale))
            },
            selectedIndex: selectedEstimateIndex,
            onSelect: { [weak self] in self?.selectEstimate($0) }
        )
    }
}
