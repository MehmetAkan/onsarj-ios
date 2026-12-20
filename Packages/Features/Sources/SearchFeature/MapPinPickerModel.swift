import CoreLocation
import Foundation
import MapEngine
import Observation
import OnsarjDomain

/// Haritada iğneyle yer seçmenin durumu (kayıt kipinde "Haritada seç").
///
/// İğne haritanın ortasında sabit durur; kullanıcı haritayı kaydırır. Kamera durunca ortadaki nokta `center` olur ve
/// `debounce` kadar beklendikten sonra adresi istenir (`PlaceSearching.address(at:)`). Adres bulunamazsa ya da
/// istenemezse (bağlantı yok) nokta yine seçilebilir; adı "Seçilen konum" olur.
///
/// Harita başlangıçta `start` çevresinde açılır (kullanıcının son konumu); bilinmiyorsa konumu izler, konum hiç
/// gelmezse dünya görünümünde kalır ve kullanıcı kaydırarak bulur.
@MainActor
@Observable
final class MapPinPickerModel {
    enum AddressState: Equatable {
        /// Henüz bir nokta yok (harita ilk kez durmadı).
        case idle
        case resolving
        case found(RoutePoint)
        /// Adres yok ya da alınamadı.
        case unavailable
    }

    /// Adres istemeden önce kameranın durmuş kalması gereken süre.
    static let defaultDebounce = Duration.milliseconds(400)
    /// Başlangıç bölgesinin, başlangıç noktasından her yöne uzaklığı (derece; ~400 m, sokak düzeyi).
    static let startSpanDegrees = 0.004

    let kind: SavedPlace.Kind
    let camera: MapCamera
    /// Haritanın ortasındaki, iğnenin gösterdiği nokta.
    private(set) var center: GeoCoordinate?
    private(set) var address: AddressState = .idle
    /// Kullanıcının son konumu (haritadaki konum göstergesi).
    private(set) var userLocation: CLLocation?

    @ObservationIgnored private let places: any PlaceSearching
    @ObservationIgnored private let locationUpdates: @MainActor () -> AsyncStream<CLLocation>
    @ObservationIgnored private let debounce: Duration

    init(
        kind: SavedPlace.Kind,
        start: GeoCoordinate?,
        places: any PlaceSearching,
        locationUpdates: @escaping @MainActor () -> AsyncStream<CLLocation>,
        debounce: Duration = defaultDebounce
    ) {
        self.kind = kind
        self.places = places
        self.locationUpdates = locationUpdates
        self.debounce = debounce
        camera = MapCamera(initialRegion: start.map(Self.region(around:)))
        if start == nil {
            camera.followUser()
        }
    }

    /// Kamera durdu: görünen bölgenin ortası iğnenin noktasıdır.
    func cameraDidIdle(_ visible: GeoBoundingBox) {
        let point = Self.center(of: visible)
        guard point != center else { return }
        center = point
        address = .resolving
    }

    /// İğnenin noktasının adresini ister. Nokta değişince görev iptal edilir; eski yanıt yok sayılır.
    func resolveAddress() async {
        guard let point = center else { return }
        guard (try? await Task.sleep(for: debounce)) != nil else { return }
        let result: AddressState
        do {
            result = .found(try await places.address(at: point))
        } catch is CancellationError {
            return
        } catch {
            result = .unavailable
        }
        guard !Task.isCancelled, point == center else { return }
        address = result
    }

    /// Kaydedilecek nokta; adres alınırken `nil`. Adres yoksa ad `fallbackName`, alt satır yok.
    func pickedPoint(fallbackName: String) -> RoutePoint? {
        guard let center else { return nil }
        switch address {
        case .idle, .resolving:
            return nil
        case .found(let point):
            return point
        case .unavailable:
            return RoutePoint(kind: .place(name: fallbackName, subtitle: nil, coordinate: center))
        }
    }

    /// "Konumuma dön".
    func recenter() {
        camera.followUser()
    }

    /// Konum akışını dinler (konum göstergesi ve konumu izleme). Ekran kapanınca görevle biter.
    func trackLocation() async {
        for await location in locationUpdates() {
            userLocation = location
        }
    }

    private static func region(around point: GeoCoordinate) -> MapCamera.Region {
        MapCamera.Region(
            west: point.longitude - startSpanDegrees, south: point.latitude - startSpanDegrees,
            east: point.longitude + startSpanDegrees, north: point.latitude + startSpanDegrees)
    }

    /// Ekrandaki bölgenin ortası. Harita Web Mercator'dur: enlemin ortası Mercator `y`'sinin ortalamasıdır (düz
    /// ortalama büyük bölgelerde güneye kayar).
    static func center(of box: GeoBoundingBox) -> GeoCoordinate {
        func mercatorY(_ latitude: Double) -> Double {
            log(tan(.pi / 4 + latitude * .pi / 360))
        }
        let y = (mercatorY(box.southWest.latitude) + mercatorY(box.northEast.latitude)) / 2
        return GeoCoordinate(
            latitude: atan(sinh(y)) * 180 / .pi,
            longitude: (box.southWest.longitude + box.northEast.longitude) / 2)
    }
}
