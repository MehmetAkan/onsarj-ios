import MapboxMaps
import OnsarjDomain
import UIKit

/// Haritadaki istasyon katmanı (CLAUDE.md 5.4): GeoJSON kaynağı, kaynak düzeyinde kümeleme ve sembol
/// katmanları. Pinler görünüm olarak değil, stile eklenen görsellerle çizilir (`StationImageFactory`).
///
/// - **Kaynaklar:** tüm istasyonlar kümelenen kaynakta; seçili istasyon ayrıca kümelenmeyen küçük bir
///   kaynakta durur, böylece seçili pin hiçbir yakınlaşmada kümeye karışmaz ve seçim değişince binlerce
///   kayıt yeniden yüklenmez. Backend'in kümeleri (çok eşleşmede istasyonların yerine gelir) kümelenmeyen ayrı bir
///   kaynakta, istemci kümeleriyle aynı görsellerle çizilir.
/// - **Katmanlar** (aşağıdan yukarı): pinler, kümeler, seçili pin. Stilin en üstüne, yer adlarının da
///   üstüne eklenir: Standard'ın `top` yuvası şehir ve semt adlarının altında kalır ve adlar pinlerin
///   üstüne biner. Kullanıcının konum noktası (`puck`) varsa katmanlar onun altına girer; nokta sonradan
///   eklenirse zaten en üste eklenir. Konum noktası pinlerin altında kalmaz.
/// - **Dokunma:** pine dokununca `onStationTapped`, kümeye dokununca kümenin açıldığı yakınlaşmaya
///   yumuşak geçiş (backend kümesinde backend'in verdiği `expansion_zoom`), boş haritaya dokununca `onMapTapped`.
@MainActor
final class StationLayer {
    var onStationTapped: ((Station.ID) -> Void)?
    var onMapTapped: (() -> Void)?

    private enum ID {
        /// Mapbox'ın konum noktası katmanı.
        static let puck = "puck"
        static let source = "onsarj-stations"
        static let selectedSource = "onsarj-stations-selected"
        static let serverClusterSource = "onsarj-station-server-clusters"
        static let serverClusters = "onsarj-station-server-cluster-symbols"
        static let pins = "onsarj-station-pins"
        static let clusters = "onsarj-station-clusters"
        static let selectedPin = "onsarj-station-selected-pin"
    }

    /// İstasyon katmanlarının en alttakinin kimliği; rota katmanları bunun altına eklenir (`RouteLayer`).
    static let lowestLayerID = ID.pins
    /// İstasyon katmanlarının en üsttekinin kimliği; rota balonları bunun üstüne eklenir (`RouteLayerSupport`).
    static let highestLayerID = ID.selectedPin

    private enum Property {
        static let stationID = "stationID"
        static let image = "image"
        static let pointCount = "point_count"
        /// Backend kümesinin açılma yakınlaşması (`StationCluster.expansionZoom`).
        static let expansionZoom = "expansion_zoom"
    }

    /// Kümeleme: birleşme yarıçapı (pt) ve kümelemenin süreceği en büyük yakınlaşma. Yarıçap küçük pinin boyu
    /// kadardır: yalnızca üst üste binen pinler birleşir. Mapbox kümeleri tam sayı yakınlaşmada hesaplar (12,9'da
    /// 12'nin kümeleri görünür); 12 ve üstünde (şehir içi, birkaç km'lik görünüm) her istasyon tek başına görünür
    /// (proje sahibinin kararı, 2026-12-23; önceki değerler 50 pt ve 14).
    private enum Clustering {
        static let radius: Double = 28
        static let maxZoom: Double = 11
    }

    /// Küçük pinin (`StationCompactPinView`) yakınlaşmaya göre boyu, görselin katı olarak: 11'de ~22 pt, 14'te
    /// ~26 pt, 16 ve sonrasında görselin kendi boyu (30 pt); arası doğrusal.
    private static var compactPinSize: Exp {
        Exp(.interpolate) {
            Exp(.linear)
            Exp(.zoom)
            11.0
            0.73
            14.0
            0.87
            16.0
            1.0
        }
    }

    /// Pine yakın dokunuşun kabul edildiği kare (pt): dokunma alanı en az `Spacing.minTapTarget` kalır.
    private static let tapTolerance: CGFloat = 44

    /// Kümeye dokununca yakınlaşma geçişinin süresi (sn).
    private static let expansionDuration: TimeInterval = 0.5

    private weak var mapView: MapboxMaps.MapView?
    private let images: StationImageFactory
    private var stations: [Station] = []
    private var serverClusters: [StationCluster] = []
    private var selectedID: Station.ID?
    private var cancelables: [AnyCancelable] = []

    init(mapView: MapboxMaps.MapView, displayScale: CGFloat) {
        self.mapView = mapView
        images = StationImageFactory(displayScale: displayScale)
        observe(mapView.mapboxMap)
        addInteractions(to: mapView.mapboxMap)
    }

    /// Haritadaki istasyonlardan kimliği verilen.
    func station(withID id: Station.ID) -> Station? {
        stations.first { $0.id == id }
    }

    /// İstasyonları, backend kümelerini ve seçimi haritaya verir; yalnızca değişen kısmı günceller.
    func update(stations: [Station], clusters: [StationCluster], selectedID: Station.ID?) {
        if stations != self.stations {
            self.stations = stations
            images.loadLogos(for: stations)
            pushStations()
        }
        if clusters != serverClusters {
            serverClusters = clusters
            pushServerClusters()
        }
        if selectedID != self.selectedID {
            self.selectedID = selectedID
            pushSelection()
        }
    }

    /// Pinleri ve kümeleri gizler ya da gösterir (plan sonucunda yalnızca rota ve şarj durakları görünür).
    func setHidden(_ hidden: Bool) {
        guard hidden != isHidden else { return }
        isHidden = hidden
        applyVisibility()
    }

    private var isHidden = false

    private func applyVisibility() {
        guard let map = mapView?.mapboxMap else { return }
        let visibility: Visibility = isHidden ? .none : .visible
        for id in [ID.pins, ID.clusters, ID.serverClusters, ID.selectedPin] where map.layerExists(withId: id) {
            try? map.setLayerProperty(for: id, property: "visibility", value: visibility.rawValue)
        }
    }

    // MARK: - Stil

    private func observe(_ map: MapboxMap) {
        map.onStyleLoaded.observe { [weak self] _ in self?.install() }.store(in: &cancelables)
        map.onStyleImageMissing
            .observe { [weak self, weak map] event in
                guard let self, let map, let image = images.image(named: event.imageId) else { return }
                try? map.addImage(image, id: event.imageId)
            }
            .store(in: &cancelables)
        images.onImagesChanged = { [weak map] redrawn in
            guard let map else { return }
            for (key, image) in redrawn where map.imageExists(withId: key.name) {
                try? map.addImage(image, id: key.name)
            }
        }
    }

    /// Stil her yüklendiğinde (tema değişimi dahil) kaynaklar ve katmanlar yeniden kurulur.
    private func install() {
        guard let map = mapView?.mapboxMap, !map.sourceExists(withId: ID.source) else { return }
        var source = GeoJSONSource(id: ID.source)
        source.data = .featureCollection(FeatureCollection(features: []))
        source.cluster = true
        source.clusterRadius = Clustering.radius
        source.clusterMaxZoom = Clustering.maxZoom
        var selectedSource = GeoJSONSource(id: ID.selectedSource)
        selectedSource.data = .featureCollection(FeatureCollection(features: []))
        var serverClusterSource = GeoJSONSource(id: ID.serverClusterSource)
        serverClusterSource.data = .featureCollection(FeatureCollection(features: []))
        try? map.addSource(source)
        try? map.addSource(selectedSource)
        try? map.addSource(serverClusterSource)
        let position: LayerPosition? = map.layerExists(withId: ID.puck) ? .below(ID.puck) : nil
        try? map.addLayer(pinLayer(id: ID.pins, source: ID.source, isSelected: false), layerPosition: position)
        try? map.addLayer(clusterLayer(id: ID.clusters, source: ID.source), layerPosition: position)
        try? map.addLayer(
            clusterLayer(id: ID.serverClusters, source: ID.serverClusterSource), layerPosition: position)
        try? map.addLayer(
            pinLayer(id: ID.selectedPin, source: ID.selectedSource, isSelected: true), layerPosition: position)
        pushStations()
        pushServerClusters()
        pushSelection()
        applyVisibility()
    }

    /// Pin katmanı. Seçili pin büyük çizimdir (sap ve müsaitlik noktası; konum noktası sapın ucu), diğerleri küçük
    /// dairedir (konum noktası merkez) ve yakınlaşmayla büyür.
    private func pinLayer(id: String, source: String, isSelected: Bool) -> SymbolLayer {
        var layer = SymbolLayer(id: id, source: source)
        layer.filter = pinFilter(excluding: nil)
        layer.iconImage = .expression(Exp(.get) { Property.image })
        if isSelected {
            layer.iconAnchor = .constant(.bottom)
            layer.iconOffset = .constant([0, Double(StationPinView.Metrics.anchorFromBottom(isSelected: true))])
        } else {
            layer.iconAnchor = .constant(.center)
            layer.iconSize = .expression(Self.compactPinSize)
        }
        layer.iconAllowOverlap = .constant(true)
        layer.iconIgnorePlacement = .constant(true)
        layer.iconEmissiveStrength = .constant(1)
        return layer
    }

    /// Küme görselinin adı: ön ek ve sayı yazısı (1000 ve üstü "999+", `StationClusterView.label`). İstemci ve
    /// backend kümeleri aynı katmanı kullanır; ikisinde de sayı `point_count` özelliğindedir.
    private func clusterLayer(id: String, source: String) -> SymbolLayer {
        let maximum = StationClusterView.Metrics.maximumShownCount
        var layer = SymbolLayer(id: id, source: source)
        layer.filter = Exp(.has) { Property.pointCount }
        layer.iconImage = .expression(
            Exp(.concat) {
                StationImageKey.clusterPrefix
                Exp(.switchCase) {
                    Exp(.gt) {
                        Exp(.get) { Property.pointCount }
                        Double(maximum)
                    }
                    "\(maximum)+"
                    Exp(.toString) { Exp(.get) { Property.pointCount } }
                }
            })
        layer.iconAllowOverlap = .constant(true)
        layer.iconIgnorePlacement = .constant(true)
        layer.iconEmissiveStrength = .constant(1)
        return layer
    }

    /// Kümelenmemiş pinler; seçili istasyon kendi katmanında çizildiği için burada atlanır.
    private func pinFilter(excluding id: Station.ID?) -> Exp {
        Exp(.all) {
            Exp(.not) { Exp(.has) { Property.pointCount } }
            Exp(.neq) {
                Exp(.get) { Property.stationID }
                id?.rawValue ?? ""
            }
        }
    }

    // MARK: - Veri

    private func pushStations() {
        guard let map = mapView?.mapboxMap, map.sourceExists(withId: ID.source) else { return }
        let features = stations.map { feature(for: $0, isSelected: false) }
        map.updateGeoJSONSource(withId: ID.source, geoJSON: .featureCollection(FeatureCollection(features: features)))
    }

    private func pushServerClusters() {
        guard let map = mapView?.mapboxMap, map.sourceExists(withId: ID.serverClusterSource) else { return }
        let features = serverClusters.map { cluster in
            var feature = Feature(
                geometry: Point(
                    CLLocationCoordinate2D(
                        latitude: cluster.coordinate.latitude, longitude: cluster.coordinate.longitude)))
            feature.properties = [
                Property.pointCount: .number(Double(cluster.count)),
                Property.expansionZoom: .number(cluster.expansionZoom),
            ]
            return feature
        }
        map.updateGeoJSONSource(
            withId: ID.serverClusterSource, geoJSON: .featureCollection(FeatureCollection(features: features)))
    }

    private func pushSelection() {
        guard let map = mapView?.mapboxMap, map.sourceExists(withId: ID.selectedSource) else { return }
        let selected = selectedID.flatMap(station(withID:)).map { [feature(for: $0, isSelected: true)] } ?? []
        map.updateGeoJSONSource(
            withId: ID.selectedSource, geoJSON: .featureCollection(FeatureCollection(features: selected)))
        let filter = pinFilter(excluding: selectedID)
        try? map.updateLayer(withId: ID.pins, type: SymbolLayer.self) { $0.filter = filter }
    }

    private func feature(for station: Station, isSelected: Bool) -> Feature {
        let image = StationImageKey.pin(for: station, isSelected: isSelected)
        var feature = Feature(
            geometry: Point(
                CLLocationCoordinate2D(
                    latitude: station.coordinate.latitude, longitude: station.coordinate.longitude)))
        feature.identifier = .string(station.id.rawValue)
        feature.properties = [
            Property.stationID: .string(station.id.rawValue),
            Property.image: .string(image.name),
        ]
        return feature
    }

    // MARK: - Dokunma

    private func addInteractions(to map: MapboxMap) {
        for layer in [ID.pins, ID.selectedPin] {
            cancelables.append(
                AnyCancelable(
                    map.addInteraction(
                        TapInteraction(.layer(layer)) { [weak self] feature, _ in
                            guard case .string(let id)? = feature.properties[Property.stationID] else { return false }
                            self?.onStationTapped?(Station.ID(id))
                            return true
                        }
                    )))
        }
        addClusterInteractions(to: map)
        cancelables.append(
            AnyCancelable(
                map.addInteraction(
                    TapInteraction { [weak self] context in
                        self?.handleTapNearPins(at: context.point)
                        return false
                    }
                )))
    }

    /// Hiçbir pinin üstüne denk gelmeyen dokunuş: küçük pinin dokunma alanı `tapTolerance` kadardır. Bu karenin
    /// içinde pin varsa dokunulan noktaya (ekranda) en yakın olanı seçilir; yoksa boş haritaya dokunulmuştur.
    private func handleTapNearPins(at point: CGPoint) {
        guard let map = mapView?.mapboxMap, !isHidden else {
            onMapTapped?()
            return
        }
        let side = Self.tapTolerance
        let rect = CGRect(x: point.x - side / 2, y: point.y - side / 2, width: side, height: side)
        let options = RenderedQueryOptions(layerIds: [ID.pins], filter: nil)
        map.queryRenderedFeatures(with: rect, options: options) { [weak self, weak map] result in
            guard let self else { return }
            let nearest = (try? result.get())?
                .compactMap { queried -> (id: String, distance: CGFloat)? in
                    let feature = queried.queriedFeature.feature
                    guard case .string(let id)? = feature.properties?[Property.stationID],
                        case .point(let pin)? = feature.geometry, let screen = map?.point(for: pin.coordinates)
                    else { return nil }
                    return (id, hypot(screen.x - point.x, screen.y - point.y))
                }
                .min { $0.distance < $1.distance }
            if let nearest {
                onStationTapped?(Station.ID(nearest.id))
            } else {
                onMapTapped?()
            }
        }
    }

    /// İstemcinin ve backend'in kümelerine dokunma: ikisi de kümenin açıldığı yakınlaşmaya gider; istemci kümesinde
    /// bu düzeyi Mapbox, backend kümesinde backend verir.
    private func addClusterInteractions(to map: MapboxMap) {
        cancelables.append(
            AnyCancelable(
                map.addInteraction(
                    TapInteraction(.layer(ID.clusters)) { [weak self] feature, context in
                        self?.expandCluster(feature.originalFeature, at: context.coordinate)
                        return true
                    }
                )))
        cancelables.append(
            AnyCancelable(
                map.addInteraction(
                    TapInteraction(.layer(ID.serverClusters)) { [weak self] feature, context in
                        self?.expandServerCluster(feature.originalFeature, at: context.coordinate)
                        return true
                    }
                )))
    }

    /// Haritayı kümenin dağıldığı yakınlaşmaya, kümenin üzerine yumuşakça götürür.
    private func expandCluster(_ cluster: Feature, at coordinate: CLLocationCoordinate2D) {
        guard let mapView else { return }
        let center: CLLocationCoordinate2D =
            if case .point(let point)? = cluster.geometry { point.coordinates } else { coordinate }
        let expand = { [weak mapView] (result: Result<FeatureExtensionValue, Error>) in
            guard let mapView, case .success(let value) = result, let zoom = (value.value as? NSNumber)?.doubleValue
            else { return }
            mapView.viewport.idle()
            mapView.camera.ease(to: CameraOptions(center: center, zoom: zoom), duration: Self.expansionDuration)
        }
        mapView.mapboxMap.getGeoJsonClusterExpansionZoom(forSourceId: ID.source, feature: cluster, completion: expand)
    }

    /// Haritayı backend kümesinin üzerine, backend'in verdiği açılma yakınlaşmasına yumuşakça götürür.
    private func expandServerCluster(_ cluster: Feature, at coordinate: CLLocationCoordinate2D) {
        guard let mapView, case .number(let zoom)? = cluster.properties?[Property.expansionZoom] else { return }
        let center: CLLocationCoordinate2D =
            if case .point(let point)? = cluster.geometry { point.coordinates } else { coordinate }
        mapView.viewport.idle()
        mapView.camera.ease(to: CameraOptions(center: center, zoom: zoom), duration: Self.expansionDuration)
    }
}
