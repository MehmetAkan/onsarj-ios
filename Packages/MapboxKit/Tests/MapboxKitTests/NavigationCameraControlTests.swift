import CoreGraphics
import OnsarjDomain
import Testing

@testable import NavigationEngine

/// Navigasyon kamerasının kararları: seçilen yakınlık, takip ve serbest gezinme.
@Suite("Navigasyon kamerası")
@MainActor
struct NavigationCameraControlTests {
    /// Komutları kaydeden sahte harita.
    final class FakeTarget: NavigationCameraTarget {
        var currentZoom: Double?
        private(set) var followed: [Double?] = []
        private(set) var shown: [Double] = []
        private(set) var routeShown = 0
        private(set) var focused: [GeoCoordinate] = []

        init(zoom: Double?) { currentZoom = zoom }

        func follow(zoom: Double?) { followed.append(zoom) }
        func showRoute() { routeShown += 1 }
        func focus(on coordinate: GeoCoordinate) { focused.append(coordinate) }
        private(set) var fitted: [[GeoCoordinate]] = []
        func fit(_ coordinates: [GeoCoordinate]) { fitted.append(coordinates) }
        var panned: [CGPoint] = []
        var viewSize = CGSize(width: 800, height: 480)
        func pan(byX dx: Double, y dy: Double) { panned.append(CGPoint(x: dx, y: dy)) }
        func show(zoom: Double) {
            shown.append(zoom)
            currentZoom = zoom
        }
    }

    private func make(zoom: Double? = 14) -> (NavigationCameraControl, FakeTarget) {
        let control = NavigationCameraControl()
        let target = FakeTarget(zoom: zoom)
        control.target = target
        return (control, target)
    }

    @Test("Takipteyken + ve − yakınlığı seçer, takip sürer")
    func zoomButtonsWhileFollowing() {
        let (control, target) = make()
        control.zoomIn()
        control.zoomIn()
        control.zoomOut()
        #expect(target.followed == [15, 16, 15])
        #expect(control.chosenZoom == 15)
        #expect(control.isFollowing)
    }

    @Test("Seçilen yakınlık sınırların dışına çıkmaz")
    func zoomIsClamped() {
        let (control, target) = make(zoom: 17.6)
        control.zoomIn()
        control.zoomIn()
        #expect(target.followed.last == NavigationCameraControl.zoomRange.upperBound)
    }

    @Test("Takipteyken parmakla yakınlaştırma yakınlığı seçer ve takibi sürdürür")
    func pinchWhileFollowing() {
        let (control, target) = make()
        target.currentZoom = 16.4
        control.userDidZoom()
        #expect(control.isFollowing)
        #expect(control.chosenZoom == 16.4)
        #expect(target.followed == [16.4])
    }

    @Test("Kaydırma takibi bırakır; gezinirken yakınlaştırma takibi başlatmaz, seçilen yakınlığı değiştirmez")
    func browsing() {
        let (control, target) = make()
        control.zoomIn()
        control.userDidBrowse()
        #expect(!control.isFollowing)

        target.currentZoom = 12
        control.userDidZoom()
        control.zoomOut()
        control.routeDidChange()
        #expect(!control.isFollowing)
        #expect(control.chosenZoom == 15)
        #expect(target.followed == [15], "Gezinirken takibe dönülmemeli")
        #expect(target.shown == [11])
    }

    @Test("Konuma dönüş takibe seçilen yakınlıkla döner; seçilmediyse otomatik yakınlıkla")
    func recenter() {
        let (control, target) = make()
        control.userDidBrowse()
        control.recenter()
        #expect(control.isFollowing)
        #expect(target.followed == [nil])

        control.zoomOut()
        control.userDidBrowse()
        control.recenter()
        #expect(target.followed == [nil, 13, 13])
    }

    @Test("Rotanın tamamı takibi bırakır; yeni rota kamerayı oynatmaz, konuma dönüş seçilen yakınlıkla döner")
    func showRoute() {
        let (control, target) = make()
        control.zoomIn()
        control.showRoute()
        control.routeDidChange()
        #expect(!control.isFollowing)
        #expect(target.routeShown == 1)
        control.recenter()
        #expect(control.isFollowing)
        #expect(target.followed == [15, 15])
    }

    @Test("Yeni rota takipteyse seçilen yakınlıkla izlenir")
    func routeChangeWhileFollowing() {
        let (control, target) = make()
        control.routeDidChange()
        control.zoomIn()
        control.routeDidChange()
        #expect(target.followed == [nil, 15, 15])
    }

    @Test("Noktaya odak takibi bırakır; yeni rota kamerayı oynatmaz, konuma dönüş takibe döner")
    func focusOnCoordinate() {
        let (control, target) = make()
        let stop = GeoCoordinate(latitude: 37.06, longitude: 37.38)
        control.focus(on: stop)
        control.routeDidChange()
        #expect(!control.isFollowing)
        #expect(target.focused == [stop])
        #expect(target.followed.isEmpty)
        control.recenter()
        #expect(control.isFollowing)
        #expect(target.followed == [nil])
    }

    @Test("Kaydırma takibi bırakır ve haritaya gider; yeni rota kamerayı oynatmaz")
    func pan() {
        let (control, target) = make()
        control.pan(byX: 40, y: -20)
        control.routeDidChange()
        #expect(!control.isFollowing)
        #expect(target.panned == [CGPoint(x: 40, y: -20)])
        #expect(target.followed.isEmpty)
        #expect(control.viewSize == CGSize(width: 800, height: 480))
    }

    @Test("Noktaları sığdırmak takibi bırakır; boş listede kamera değişmez")
    func showCoordinates() {
        let (control, target) = make()
        control.show([])
        #expect(control.isFollowing)
        #expect(target.fitted.isEmpty)
        let points = [
            GeoCoordinate(latitude: 37.06, longitude: 37.38), GeoCoordinate(latitude: 37.10, longitude: 37.40),
        ]
        control.show(points)
        control.routeDidChange()
        #expect(!control.isFollowing)
        #expect(target.fitted == [points])
        #expect(target.followed.isEmpty)
    }
}
