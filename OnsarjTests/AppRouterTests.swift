import AuthFeature
import OnsarjDomain
import StationDetailFeature
import Testing

@testable import Onsarj

@MainActor
@Suite("AppRouter")
struct AppRouterTests {
    @Test(
        "Açılış hedefi akışa çevrilir",
        arguments: [
            (LaunchDestination.welcome, AppRouter.Flow.welcome),
            (.nameEntry, .nameEntry),
            (.home, .home),
        ]
    )
    func launchFlow(destination: LaunchDestination, flow: AppRouter.Flow) {
        #expect(AppRouter(flow: AppRouter.Flow(destination)).flow == flow)
    }

    @Test("Açılış akışı bitince ana haritaya geçilir")
    func completingLaunchFlowOpensHome() {
        let router = AppRouter(flow: .welcome)
        router.completeLaunchFlow()
        #expect(router.flow == .home)
    }

    @Test("Çıkış ve hesap silme Ayarlar'ı kapatır ve karşılamaya döner (K-30)")
    func signOutReturnsToWelcome() {
        let router = AppRouter(flow: .home)
        router.isSettingsPresented = true
        router.didSignOut()
        #expect(!router.isSettingsPresented)
        #expect(router.flow == .welcome)
    }

    @Test("Oturum bitti şeridi her bildirimde yeni kimlik alır")
    func sessionEndedNotice() {
        let router = AppRouter(flow: .home)
        router.sessionDidEnd()
        let first = router.sessionEndedNotice
        router.sessionDidEnd()
        #expect(first != nil)
        #expect(router.sessionEndedNotice != first)
    }

    @Test("403 modalı açık sayfanın üstünde açılır; başka sayfa açıksa açılmaz")
    func registrationRequiredHost() {
        let router = AppRouter(flow: .home)
        #expect(router.registrationRequiredHost == .root)
        router.isSettingsPresented = true
        #expect(router.registrationRequiredHost == .settings)
        router.isSettingsPresented = false
        router.garage = .vehicles
        #expect(router.registrationRequiredHost == nil)
        router.garage = nil
        router.routeDraft = RouteDraft(fromCurrentLocationTo: RoutePoint(kind: .station(Self.station)))
        #expect(router.registrationRequiredHost == .route)
    }

    private static let station = Station(
        id: Station.ID("st_1"), name: "Merkez",
        network: ChargingNetwork(id: ChargingNetwork.ID("net_zes"), name: "ZES"),
        coordinate: GeoCoordinate(latitude: 36.9, longitude: 30.7), availability: .available)

    @Test("İstasyon detayı açıkken ana sayfanın alt sayfası gizlenir, kapanınca geri gelir")
    func stationDetailHidesHomeSheet() {
        let router = AppRouter(flow: .home)
        #expect(!router.hidesHomeSheet)

        router.mapSelectionChanged(Self.station)
        #expect(router.hidesHomeSheet)

        router.closeStationSheet()
        #expect(!router.hidesHomeSheet)
    }

    @Test("Yakındaki istasyonlar listesi açıkken de ana sayfanın alt sayfası gizlenir")
    func nearbyStationsHideHomeSheet() {
        let router = AppRouter(flow: .home)
        router.openNearbyStations(from: .mapCenter(GeoCoordinate(latitude: 36.9, longitude: 30.7)))
        #expect(router.hidesHomeSheet)

        router.closeStationSheet()
        #expect(!router.hidesHomeSheet)
    }
}
