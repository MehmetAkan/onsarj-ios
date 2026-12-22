import CoreGraphics
import OnsarjDomain

/// Haritadaki istasyon içeriği: gösterilecek istasyonlar, seçim ve kullanıcı etkileşimleri. Dışarıya
/// yalnızca Domain tipleri açılır (CLAUDE.md 5.3 kural 3).
public struct MapStations {
    /// Gösterilecek istasyonlar; harita bunları kümeleyerek çizer.
    public var stations: [Station]
    /// Backend'in kümeleri (eşleşme çok olduğunda istasyonların yerine gelir); harita bunları kümelemeden, istemci
    /// kümeleriyle aynı görünümde çizer. Dokununca harita sabit bir adım yakınlaşır.
    public var clusters: [StationCluster]
    /// Seçili istasyon; pini büyür ve çerçevesi yeşil olur.
    public var selectedID: Station.ID?
    /// Seçili istasyonun konumu. Pin o an haritada yüklü olmasa da (ör. listeden uzaktaki bir istasyon
    /// seçildiğinde) harita bu noktayı ortalar; `nil` ise yüklü pinin konumu kullanılır.
    public var selectedCoordinate: GeoCoordinate?
    /// Haritanın altını kapatan alanın yüksekliği (alt sayfa ve üstündeki butonlar). Seçili pin bu alanın
    /// üstünde kalan bölgenin ortasına getirilir; seçim sürerken değer değişirse (ör. üstte bir sayfa açıldı)
    /// pin yeniden ortalanır.
    public var obscuredBottom: CGFloat
    /// Bir pine dokunulduğunda.
    public var onStationTapped: (Station.ID) -> Void
    /// Pin veya küme dışında, haritanın boş bir yerine dokunulduğunda.
    public var onMapTapped: () -> Void
    /// Haritadaki bir yer simgesine (hastane, müze, AVM…) dokunulduğunda; yer adı ve simgenin koordinatıyla.
    /// `nil` ise yer simgeleri dokunmaya kapalıdır ve dokunuş `onMapTapped`'e gider.
    public var onPlaceTapped: ((RoutePoint) -> Void)?
    /// Kamera durduğunda, ekranda görünen bölge ve yakınlaşma düzeyiyle (0–22). Kamera kullanıcının konumunu
    /// izlerken hiç durmaz; o sırada en sık saniyede bir çağrılır.
    public var onCameraIdle: (GeoBoundingBox, Double) -> Void

    public init(
        stations: [Station] = [],
        clusters: [StationCluster] = [],
        selectedID: Station.ID? = nil,
        selectedCoordinate: GeoCoordinate? = nil,
        obscuredBottom: CGFloat = 0,
        onStationTapped: @escaping (Station.ID) -> Void = { _ in },
        onMapTapped: @escaping () -> Void = {},
        onPlaceTapped: ((RoutePoint) -> Void)? = nil,
        onCameraIdle: @escaping (GeoBoundingBox, Double) -> Void = { _, _ in }
    ) {
        self.stations = stations
        self.clusters = clusters
        self.selectedID = selectedID
        self.selectedCoordinate = selectedCoordinate
        self.obscuredBottom = obscuredBottom
        self.onStationTapped = onStationTapped
        self.onMapTapped = onMapTapped
        self.onPlaceTapped = onPlaceTapped
        self.onCameraIdle = onCameraIdle
    }
}
