import Observation
import OnsarjDomain

/// Haritanın kamerası: başlangıç bölgesi ve kullanıcının konumunu izleme.
///
/// Ekran modeli kamerayı oluşturur ve `MapView`'a verir. Model kameraya ne istediğini söyler
/// (`followUser()`); kameranın haritayı nasıl hareket ettireceği `MapView`'un işidir.
/// Harita henüz ekrana gelmeden verilen istek saklanır ve harita kurulunca uygulanır.
@MainActor
@Observable
public final class MapCamera {
    /// Haritada bir bölge: sınır kutusu, derece cinsinden. `west <= east`; 180. boylamı geçmez.
    public struct Region: Sendable, Equatable {
        public let west: Double
        public let south: Double
        public let east: Double
        public let north: Double

        public init(west: Double, south: Double, east: Double, north: Double) {
            self.west = west
            self.south = south
            self.east = east
            self.north = north
        }
    }

    /// Kullanıcının konumu izlenirken kullanılan yakınlaştırma: sokak düzeyi.
    static let followZoom: Double = 15

    /// Harita ilk açıldığında ekrana sığdırılan bölge. `nil` ise harita dünyanın tamamıyla açılır.
    public let initialRegion: Region?

    /// Kamera kullanıcının konumunu izliyor mu.
    ///
    /// `followUser()` ile `true` olur. Kullanıcı haritayı elle kaydırınca kamera izlemeyi
    /// bırakır ve değer `false` olur.
    public internal(set) var isFollowingUser = false

    /// Kamera isteklerini haritaya uygulayan nesne; `MapView` kurulunca bağlanır.
    @ObservationIgnored weak var driver: (any MapCameraDriver)?

    public init(initialRegion: Region?) {
        self.initialRegion = initialRegion
    }

    /// Kamerayı kullanıcının konumuna götürür ve konum değiştikçe izler.
    ///
    /// Konum henüz bilinmiyorsa kamera ilk konum geldiğinde oraya gider.
    public func followUser() {
        isFollowingUser = true
        driver?.followUser()
    }

    /// Bir kademe yakınlaştırır; kamera kullanıcıyı izliyorsa izlemeyi bırakmaz, konum ortada kalır.
    public func zoomIn() {
        driver?.zoom(by: Self.zoomStep, animated: true)
    }

    /// Bir kademe uzaklaştırır.
    public func zoomOut() {
        driver?.zoom(by: -Self.zoomStep, animated: true)
    }

    /// Yakınlaştırmayı `delta` kademe değiştirir, canlandırmadan (araç ekranında iki parmak hareketi). Kademe
    /// logaritmiktir: +1 haritayı iki kat büyütür.
    public func zoom(by delta: Double) {
        driver?.zoom(by: delta, animated: false)
    }

    /// Haritayı bir yöne, görünür alanın bir bölümü kadar kaydırır (araç ekranındaki kaydırma düğmeleri).
    /// Kamera kullanıcıyı izlemeyi bırakır.
    public func pan(_ direction: PanDirection) {
        isFollowingUser = false
        driver?.pan(by: direction.offset(fraction: Self.panFraction), animated: true)
    }

    /// Haritayı nokta cinsinden kaydırır (araç ekranındaki sürükleme hareketi). Pozitif `x` haritayı sağa,
    /// pozitif `y` aşağı taşır. Kamera kullanıcıyı izlemeyi bırakır.
    public func pan(byX x: Double, y: Double) {
        isFollowingUser = false
        driver?.pan(by: .points(x: x, y: y), animated: false)
    }

    /// Noktaları (ör. yer araması sonuçları) haritanın kapanmayan kısmına sığdırır; kamera kullanıcıyı izlemeyi
    /// bırakır. Liste boşsa bir şey yapmaz.
    public func show(_ coordinates: [GeoCoordinate]) {
        guard !coordinates.isEmpty else { return }
        isFollowingUser = false
        driver?.fit(coordinates)
    }

    /// Yakınlaştırma düğmelerinin bir basışta değiştirdiği kademe.
    static let zoomStep: Double = 1
    /// Yön düğmesinin bir basışta kaydırdığı pay: görünür alanın dörtte biri.
    public static let panFraction: Double = 0.25
}

extension MapCamera {
    /// Kaydırma yönü: haritanın içeriği değil, kullanıcının bakmak istediği taraf.
    public enum PanDirection: Sendable, CaseIterable {
        case up, down, left, right

        func offset(fraction: Double) -> PanOffset {
            switch self {
            case .up: .fraction(x: 0, y: fraction)
            case .down: .fraction(x: 0, y: -fraction)
            case .left: .fraction(x: fraction, y: 0)
            case .right: .fraction(x: -fraction, y: 0)
            }
        }
    }

    /// Kaydırma miktarı: haritanın görünür boyutuna oranla veya nokta cinsinden.
    enum PanOffset: Equatable {
        case fraction(x: Double, y: Double)
        case points(x: Double, y: Double)
    }
}

/// `MapCamera` isteklerini haritaya uygulayan taraf.
@MainActor
protocol MapCameraDriver: AnyObject {
    func followUser()
    func zoom(by delta: Double, animated: Bool)
    func pan(by offset: MapCamera.PanOffset, animated: Bool)
    func fit(_ coordinates: [GeoCoordinate])
}
