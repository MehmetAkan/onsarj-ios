import AuthFeature
import DesignSystem
import OnsarjDomain
import StationDetailFeature
import SwiftUI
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

    @Test("Oturum bitti bildirimi kırmızıdır ve her bildirimde yeni kimlik alır")
    func sessionEndedToast() {
        let router = AppRouter(flow: .home)
        router.sessionDidEnd()
        let first = router.homeToast
        router.sessionDidEnd()
        #expect(first?.kind == .error)
        #expect(router.homeToast?.id != first?.id)
    }

    @Test("Ana sayfadan araç eklenince garaj kapanır ve yeşil bildirim görünür")
    func vehicleAddedToast() {
        let router = AppRouter(flow: .home)
        router.garage = .addVehicle
        router.vehicleAdded()
        #expect(router.garage == nil)
        #expect(router.homeToast?.kind == .success)
    }

    @Test("403: Hedefler açıksa onun üstünde modal; hiçbir sayfa yoksa küçük modal; başka sayfa açıksa hiçbiri")
    func registrationPrompt() {
        let router = AppRouter(flow: .home)
        #expect(router.registrationPrompt == .guestPrompt)
        router.isSettingsPresented = true
        #expect(router.registrationPrompt == nil)
        router.isSettingsPresented = false
        router.garage = .vehicles
        #expect(router.registrationPrompt == nil)
        router.garage = nil
        router.routeDraft = RouteDraft(fromCurrentLocationTo: RoutePoint(kind: .station(Self.station)))
        #expect(router.registrationPrompt == .route)
    }

    @Test("Misafir: küçük modalda seçim yapılınca modal kapanır, ardından telefon sayfası itilir (K-30 ek notu)")
    func guestPromptPushesSignIn() {
        let router = AppRouter(flow: .home)
        router.promptGuest()
        #expect(router.isGuestPromptPresented)
        #expect(router.registrationPrompt == nil)

        router.guestPromptChose(.signUp)
        #expect(!router.isGuestPromptPresented)
        #expect(router.homePath.isEmpty, "Modal kapanmadan sayfa itilmez")

        router.presentPendingSignIn()
        #expect(router.homePath == NavigationPath([HomeDestination.signIn(.signUp)]))
        router.presentPendingSignIn()
        #expect(router.homePath.count == 1, "Seçim bir kez itilir")

        router.promptGuest()
        #expect(!router.isGuestPromptPresented, "Kayıt/giriş sayfası açıkken küçük modal açılmaz")
    }

    @Test("Küçük modal seçimsiz kapanırsa sayfa itilmez")
    func guestPromptClosedWithoutChoice() {
        let router = AppRouter(flow: .home)
        router.promptGuest()
        router.isGuestPromptPresented = false
        router.presentPendingSignIn()
        #expect(router.homePath.isEmpty)
    }

    @Test("Kayıt/giriş bitince haritaya dönülür; ad gerekiyorsa ad adımı açılır")
    func signInCompletion() {
        let router = AppRouter(flow: .home)
        router.homePath.append(HomeDestination.signIn(.signIn))
        router.signInFinished()
        #expect(router.homePath.isEmpty)
        #expect(router.flow == .home)

        router.homePath.append(HomeDestination.signIn(.signUp))
        router.signInNeedsName()
        #expect(router.homePath.isEmpty)
        #expect(router.flow == .nameEntry)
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
