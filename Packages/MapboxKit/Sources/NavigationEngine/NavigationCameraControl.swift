import CoreGraphics
import Observation
import OnsarjDomain

/// Navigasyon haritasının kamera kararları: takip, sürücünün seçtiği yakınlık ve serbest gezinme. Haritayı
/// (`NavigationMap`) çizen ekran bir örneğini tutar; komutlar haritaya `NavigationCameraTarget` üzerinden gider.
/// Dışarıya Mapbox tipi açılmaz (CLAUDE.md 5.3 kural 3).
///
/// **Takip:** Kamera aracın konumunu, gidiş yönünü ve navigasyonun eğim açısını izler. "+" / "−" ve takipteyken
/// iki parmakla yakınlaştırma takibi bozmaz; seçilen yakınlık sabitlenir ve navigasyon bitene kadar geçerli kalır
/// (SDK'nın otomatik yakınlığı kapanır).
///
/// **Serbest gezinme:** Kaydırma ve döndürme takibi bırakır (eğme bırakmaz; takipte açı navigasyonunkine döner).
/// Gezinirken yakınlaştırma yalnızca ekrandaki haritayı değiştirir, seçilen yakınlığı ve takibi değiştirmez; yeni
/// rota gelse de kamera yerinde kalır.
/// `recenter()` takibe seçilen yakınlıkla (hiç seçilmediyse otomatik yakınlıkla) döner.
///
/// **Rotanın tamamı:** `showRoute()` takibi bırakır ve kalan rotayı ekrana sığdırır (SDK'nın genel bakış kamerası,
/// araç ilerledikçe kalan rotaya göre güncellenir); dönüş `recenter()` ile.
///
/// **Noktaları sığdır:** `show(_:)` takibi bırakır ve noktaları ekrana sığdırır (yer araması sonuçları); dönüş
/// `recenter()` ile.
///
/// **Bir noktaya odak:** `focus(on:)` takibi bırakır ve kamerayı bir noktaya götürür (menüden seçilen şarj durağı ya
/// da yer kartındaki yer); dönüş `recenter()` ile.
@MainActor
@Observable
public final class NavigationCameraControl {
    /// Sürücünün seçebileceği yakınlık aralığı (Mapbox yakınlık düzeyi): şehirlerarası görünümden sokak düzeyine.
    static let zoomRange = 10.0...18.0
    /// "+" / "−" düğmesinin bir dokunuşta değiştirdiği yakınlık düzeyi.
    static let zoomStep = 1.0

    /// Kamera aracı izliyor mu; `false` iken konuma dönüş düğmesi sürekli görünür.
    public private(set) var isFollowing = true
    /// Sürücünün seçtiği takip yakınlığı; `nil` ise SDK'nın otomatik yakınlığı.
    private(set) var chosenZoom: Double?

    @ObservationIgnored weak var target: (any NavigationCameraTarget)?

    public init() {}

    public func zoomIn() { zoom(by: Self.zoomStep) }

    public func zoomOut() { zoom(by: -Self.zoomStep) }

    /// Kamerayı aracın konumuna, gidiş yönüne ve eğim açısına seçilen yakınlıkla döndürür.
    public func recenter() {
        isFollowing = true
        target?.follow(zoom: chosenZoom)
    }

    /// Takibi bırakır ve rotanın tamamını gösterir.
    public func showRoute() {
        isFollowing = false
        target?.showRoute()
    }

    /// Takibi bırakır ve kamerayı noktaya götürür.
    public func focus(on coordinate: GeoCoordinate) {
        isFollowing = false
        target?.focus(on: coordinate)
    }

    /// Takibi bırakır ve noktaları (ör. yer araması sonuçları ve aracın konumu) ekrana sığdırır; dönüş
    /// `recenter()` ile.
    public func show(_ coordinates: [GeoCoordinate]) {
        guard !coordinates.isEmpty else { return }
        isFollowing = false
        target?.fit(coordinates)
    }

    /// Haritanın boyutu (nokta); harita kurulmadıysa sıfır. Yön düğmeleri kaydırmayı buna oranla verir.
    public var viewSize: CGSize { target?.viewSize ?? .zero }

    /// Takibi bırakır ve haritayı kaydırır (nokta; pozitif x sağa, pozitif y aşağı sürükleme gibi).
    public func pan(byX dx: Double, y dy: Double) {
        isFollowing = false
        target?.pan(byX: dx, y: dy)
    }

    /// Sürücü haritayı kaydırdı ya da döndürdü.
    func userDidBrowse() {
        isFollowing = false
    }

    /// Sürücünün yakınlaştırma (ya da eğme) hareketi bitti; takipteyse ulaşılan yakınlık seçilen yakınlık olur.
    func userDidZoom() {
        guard isFollowing, let target else { return }
        chosenZoom = target.currentZoom.map(Self.clamped)
        target.follow(zoom: chosenZoom)
    }

    /// Oturumun rotası değişti; kamera yalnızca takipteyse yeni rotayı izlemeye döner.
    func routeDidChange() {
        guard isFollowing else { return }
        target?.follow(zoom: chosenZoom)
    }

    private func zoom(by step: Double) {
        guard let target else { return }
        if isFollowing {
            guard let base = chosenZoom ?? target.currentZoom else { return }
            let zoom = Self.clamped(base + step)
            chosenZoom = zoom
            target.follow(zoom: zoom)
        } else if let current = target.currentZoom {
            target.show(zoom: Self.clamped(current + step))
        }
    }

    private static func clamped(_ zoom: Double) -> Double {
        min(max(zoom, zoomRange.lowerBound), zoomRange.upperBound)
    }
}

/// Kamera komutlarını uygulayan harita (`NavigationMapContainer`); testlerde sahtesi kullanılır.
@MainActor
protocol NavigationCameraTarget: AnyObject {
    /// Haritanın şu anki yakınlığı; harita kurulmadıysa `nil`.
    var currentZoom: Double? { get }
    /// Takibe geçer (ya da takipte kalır); `zoom` `nil` ise yakınlığı SDK belirler.
    func follow(zoom: Double?)
    /// Takibe geçmeden ekrandaki haritanın yakınlığını değiştirir.
    func show(zoom: Double)
    /// Rotanın kalanını ekrana sığdırır.
    func showRoute()
    /// Takibi bırakıp noktayı ekranın görünen kısmının ortasına getirir.
    func focus(on coordinate: GeoCoordinate)
    /// Takibi bırakıp noktaları kuzey yukarıda, eğimsiz ekranın görünen kısmına sığdırır.
    func fit(_ coordinates: [GeoCoordinate])
    /// Takibi bırakıp haritayı sürüklenmiş gibi kaydırır (nokta).
    func pan(byX dx: Double, y dy: Double)
    /// Haritanın boyutu (nokta).
    var viewSize: CGSize { get }
}
