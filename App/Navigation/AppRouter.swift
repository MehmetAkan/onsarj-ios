import AuthFeature
import CoreGraphics
import DesignSystem
import Foundation
import HomeMapFeature
import Localization
import MapEngine
import Observation
import OnsarjDomain
import RoutePlanningFeature
import StationDetailFeature
import SwiftUI

/// Özellikler arası tek geçiş noktası (CLAUDE.md 5.3 kural 1).
///
/// Özellik ekranları kendi geçişini yapmaz; kullanıcının isteğini kapanışlarla dışarı
/// bildirir. Bu istekler burada gezinme yığınına çevrilir.
@MainActor
@Observable
final class AppRouter {
    /// Uygulamanın hangi akışta olduğu (K-30). Her akışın kendi kök ekranı vardır.
    enum Flow: Equatable {
        /// Karşılamayla başlayan kayıt/giriş akışı; atlanamaz.
        case welcome
        /// Kayıtlı ama adsız oturum: ad girilmeden haritaya geçilmez.
        case nameEntry
        /// Ana harita.
        case home

        init(_ destination: LaunchDestination) {
            switch destination {
            case .welcome: self = .welcome
            case .nameEntry: self = .nameEntry
            case .home: self = .home
            }
        }
    }

    /// `403 registration_required` gelince ne açılacağı.
    enum RegistrationPrompt: Equatable {
        /// Hiçbir sayfa açık değil: misafir için küçük modal.
        case guestPrompt
        /// Hedefler açık: kayıt/giriş modalı Hedefler'in üstünde (`signInModal`).
        case route
    }

    /// Şu anki akış.
    private(set) var flow: Flow

    /// Ana haritanın üstündeki bildirim ("Oturumun sona erdi", "Araç eklendi"); her bildirimde yeni kimlik,
    /// kapanınca `nil`.
    var homeToast: StatusToast?

    /// Kabul bekleyen yasal belgeler ("Şartlar güncellendi"); doluyken onay tam ekran açılır, kapatılamaz.
    var consentUpdate: ConsentUpdate?

    /// `403 registration_required` için açılacak modal: Hedefler açıksa onun üstünde kayıt/giriş modalı, hiçbir sayfa
    /// açık değilse küçük modal. Başka bir sayfa (arama, istasyon, garaj, Ayarlar…) açıksa ya da kayıt/giriş sayfası
    /// itilmişse `nil`: modal açılmaz, istek hatası o sayfada gösterilir.
    var registrationPrompt: RegistrationPrompt? {
        if routeDraft != nil { return .route }
        let hasOtherPage =
            isRouteOpen || isSearchPresented || isPlanOptionsPresented || isSettingsPresented
            || garage != nil || stationSheet != nil || isGuestPromptPresented || !homePath.isEmpty
        return hasOtherPage ? nil : .guestPrompt
    }

    // MARK: - Misafir (K-30 ek notu)

    /// Ana haritanın yığını; misafirin kayıt/giriş sayfaları buraya itilir (`HomeDestination`).
    var homePath = NavigationPath()

    /// Misafirin küçük modalı ("Giriş yap" / "Kaydol") açık mı.
    var isGuestPromptPresented = false

    /// Küçük modalda seçilen yol; modal kapanınca (`presentPendingSignIn`) telefon sayfası itilir. Aynı anda modal
    /// kapanıp sayfa itilmez.
    private var pendingSignIn: SignInIntent?

    /// Misafir ana haritada bir aksiyona dokundu: aksiyon yerine küçük modal açılır.
    func promptGuest() {
        guard homePath.isEmpty else { return }
        isGuestPromptPresented = true
    }

    /// Küçük modalda "Giriş yap" ya da "Kaydol" seçildi: modal kapanır, ardından telefon sayfası itilir.
    func guestPromptChose(_ intent: SignInIntent) {
        pendingSignIn = intent
        isGuestPromptPresented = false
    }

    /// Küçük modal kapandı; seçim yapıldıysa telefon sayfası ana haritanın yığınına itilir.
    func presentPendingSignIn() {
        guard let pendingSignIn else { return }
        self.pendingSignIn = nil
        homePath.append(HomeDestination.signIn(pendingSignIn))
    }

    /// Kayıt/giriş tamamlandı: sayfalar yığından çıkar, ana haritaya dönülür.
    func signInFinished() {
        homePath = NavigationPath()
    }

    /// Kayıt tamamlandı ama ad gerekiyor: sayfalar yığından çıkar, ad adımı geri dönülemeyecek biçimde açılır.
    func signInNeedsName() {
        homePath = NavigationPath()
        flow = .nameEntry
    }

    /// Arama sayfası ana haritanın üstünde büyük bir modal olarak açık mı (K-25).
    var isSearchPresented = false
    /// Ana haritada gösterilecek yer türü (kategori kartı ya da aramadaki kategori); harita her yeni istekte arar.
    var homePlaceRequest: HomePlaceRequest?

    /// Plan seçenekleri (ve ondan açılan şarj ağları sayfaları) ana haritanın üstünde modal olarak açık mı.
    var isPlanOptionsPresented = false

    /// Ayarlar (menü düğmesi) ana haritanın üstünde modal olarak açık mı. Araç, şarj ağları ve plan seçenekleri
    /// sayfaları da bu modalın yığınında açılır.
    var isSettingsPresented = false

    /// "Kaydedilenler" (yer imi düğmesi) ana haritanın üstünde modal olarak açık mı.
    var isSavedItemsPresented = false

    /// "Araçlarınız" / "Araç ekle" modalı; `nil` ise kapalı.
    var garage: GaragePresentation?

    /// Haritada seçili istasyon (pin büyür, harita ortalar). Pine dokununca detay sayfası açılır; listeden bir
    /// istasyon açılınca liste açık kalır. İstasyon sayfası kapanınca `nil` olur.
    private(set) var selectedStation: Station?

    /// Haritanın üstündeki istasyon sayfası; `nil` ise kapalı. Detay ve liste aynı anda açık olamaz.
    private(set) var stationSheet: StationSheet?

    /// Yakındaki istasyonlar listesinin süzgeçleri; oturum boyunca bellekte kalır, kalıcı saklanmaz.
    var stationListFilters = StationListFilters()

    /// İstasyon sayfasının orta kademedeki üst kenarı (global); harita seçili pini bunun üstünde kalan alanın
    /// ortasına getirir. Sayfa kapanınca `nil`.
    var stationSheetTop: CGFloat?

    /// Haritadaki seçim değişti (pine veya boş haritaya dokunuldu). Liste açık değilse pin detay sayfasını açar,
    /// boş harita kapatır. Liste açıkken harita dokunmaya kapalıdır.
    func mapSelectionChanged(_ station: Station?) {
        if case .list = stationSheet { return }
        guard !isRouteOpen else { return }
        selectedStation = station
        stationSheet = station == nil ? nil : .detail
    }

    /// Haritada bir yer simgesine dokunuldu: yer kartı açılır (açık bir istasyon ya da yer kartı varsa onun yerine
    /// geçer). Liste açıkken harita dokunmaya kapalıdır.
    func placeTapped(_ point: RoutePoint) {
        if case .list = stationSheet { return }
        guard !isRouteOpen else { return }
        selectedStation = nil
        placeDetailsPhase = .searching
        stationSheet = .place(point)
    }

    /// Açık yer kartının ayrıntı bölümünün durumu; kart boyu ve yükleniyor göstergesi buna bağlıdır.
    private(set) var placeDetailsPhase = PlaceDetailsPhase.searching

    /// Yer kartının ayrıntı bölümü durum bildirdi.
    func placeDetailsPhaseChanged(_ phase: PlaceDetailsPhase) {
        placeDetailsPhase = phase
    }

    /// Yer kartında "Yol tarifi al": kart kapanır, ardından Hedefler "Benim konumum → yer" ile açılır (aramadan yer
    /// seçmekle aynı yol).
    func placeDirectionsRequested(_ point: RoutePoint) {
        pendingRouteDraft = RouteDraft(fromCurrentLocationTo: point)
        closeStationSheet()
    }

    /// Listeden itilen detay değişti (karta dokunuldu veya geri dönüldü); harita o istasyonu seçer.
    func listSelectionChanged(_ station: Station?) {
        selectedStation = station
    }

    /// Ana sayfada bir yer türü seçildi (kategori kartı, aramadaki kategori): açık istasyon ya da yer sayfası
    /// kapanır, yerler haritada pinle gösterilir.
    func showPlacesOnMap(_ category: PlaceCategory) {
        guard !isRouteOpen else { return }
        closeStationSheet()
        homePlaceRequest = HomePlaceRequest(category: category)
    }

    /// Haritadaki arama sonucunun pinine dokunuldu: yerin kartı açılır; pinler kalır.
    func searchPlaceSelected(_ point: RoutePoint) {
        guard !isRouteOpen else { return }
        selectedStation = nil
        placeDetailsPhase = .searching
        stationSheet = .place(point)
    }

    /// Şimşek düğmesi: yakındaki istasyonlar listesi. Haritadaki seçim kalkar.
    func openNearbyStations(from origin: StationListOrigin) {
        guard !isRouteOpen else { return }
        selectedStation = nil
        stationSheet = .list(origin)
    }

    /// İstasyon sayfası kapandı (X, aşağı çekme, boş harita); seçim kalkar.
    func closeStationSheet() {
        stationSheet = nil
        selectedStation = nil
        stationSheetTop = nil
    }

    // MARK: - Rota (Hedefler)

    /// Hedefler açıkken rota taslağı; `nil` ise Hedefler kapalı.
    var routeDraft: RouteDraft?

    /// Haritada önizlenen rota; Hedefler'den gelir, Hedefler kapanınca kalkar.
    var routePreview: MapRoutePreview?

    /// Hedefler'in aramadan istediği nokta; `nil` değilse arama seçim kipinde açıktır.
    var routePick: RoutePickTarget?

    /// Hedefler sayfasının üst kenarı (global); harita rotayı bunun üstüne sığdırır.
    var routeSheetTop: CGFloat?

    /// Kapanmakta olan sayfanın (arama, istasyon) ardından açılacak taslak. Aynı anda iki sayfa sunulamaz;
    /// Hedefler, önceki sayfa kapandığında (`presentPendingRoute`) açılır.
    private var pendingRouteDraft: RouteDraft?

    /// Hedefler açık mı veya açılmak üzere mi. Açıkken haritanın ve ana sayfanın diğer sayfaları açılmaz.
    var isRouteOpen: Bool {
        routeDraft != nil || pendingRouteDraft != nil
    }

    /// Ana sayfanın alt sayfası ve yüzen düğmeleri gizli mi: Hedefler veya istasyon sayfası (detay ya da yakındaki
    /// istasyonlar listesi) açıkken iki sayfa üst üste binmez; sayfa kapanınca geri gelir.
    var hidesHomeSheet: Bool {
        isRouteOpen || stationSheet != nil
    }

    /// Haritanın üstünde açık sayfanın üst kenarı: Hedefler veya istasyon sayfası.
    var presentedSheetTop: CGFloat? {
        if routeDraft != nil { return routeSheetTop }
        return stationSheet == nil ? nil : stationSheetTop
    }

    /// Arama sayfasında bir satır seçildi: arama kapanır, ardından Hedefler "Benim konumum → nokta" ile açılır.
    func searchSelected(_ point: RoutePoint) {
        pendingRouteDraft = RouteDraft(fromCurrentLocationTo: point)
        isSearchPresented = false
    }

    /// İstasyon sayfasında "Yol tarifi al": sayfa kapanır, ardından Hedefler "Benim konumum → istasyon" ile açılır.
    func directionsRequested(to id: Station.ID) {
        guard let station = selectedStation, station.id == id else { return }
        pendingRouteDraft = RouteDraft(fromCurrentLocationTo: RoutePoint(kind: .station(station)))
        closeStationSheet()
    }

    /// Hedefler kayıtlı bir planla açıldıysa açılışın bilgisi: plan kendiliğinden başlar. Hedefler kapanınca `nil`.
    private(set) var routeLaunch: SavedPlanLaunch?

    /// "Kaydedilenler"de bir plana dokunuldu: modal kapanır, ardından Hedefler kaydın noktalarıyla açılır ve plan
    /// kendiliğinden hesaplanır.
    func savedPlanSelected(_ launch: SavedPlanLaunch) {
        pendingRouteDraft = launch.draft
        routeLaunch = launch
        isSavedItemsPresented = false
    }

    /// "Kaydedilenler"de bir yere rota istendi: modal kapanır, ardından Hedefler "Benim konumum → yer" ile açılır.
    func savedPlaceSelected(_ point: RoutePoint) {
        pendingRouteDraft = RouteDraft(fromCurrentLocationTo: point)
        isSavedItemsPresented = false
    }

    /// Ana sayfadaki "Ev" çipine dokunuldu: Hedefler "Benim konumum → Ev" ile hemen açılır (kapanacak modal yok).
    func homeShortcutSelected(_ point: RoutePoint) {
        routeDraft = RouteDraft(fromCurrentLocationTo: point)
    }

    /// "Kaydedilenler"de yer ekleme: kaydedilecek yerin türü; "Kaydedilenler"in üstünde arama kayıt kipinde açılır.
    /// `nil` ise kapalı.
    var placeSave: PlaceSaveRequest?

    /// Kayıtlı yerlerin sürümü; aramada yer kaydedilince artar, "Kaydedilenler" yerleri yeniden yükler.
    private(set) var savedPlacesRevision = 0

    /// Aramada yer kaydedildi: arama kapanır, "Kaydedilenler" yerleri yeniden yükler.
    func placeSaved() {
        placeSave = nil
        savedPlacesRevision += 1
    }

    /// Kayıtlı yerlerin değişebildiği bir modal (arama, "Kaydedilenler") kapandı: ana sayfadaki "Ev" çipi yeniden
    /// yüklenir (ev eklenmiş, taşınmış ya da silinmiş olabilir); bekleyen taslak varsa Hedefler açılır.
    func savedPlacesSheetClosed() {
        savedPlacesRevision += 1
        presentPendingRoute()
    }

    /// Önceki sayfa kapandı; bekleyen taslak varsa Hedefler açılır.
    func presentPendingRoute() {
        guard let pendingRouteDraft else { return }
        self.pendingRouteDraft = nil
        routeDraft = pendingRouteDraft
    }

    /// Arama seçim kipinde bir nokta seçildi: taslağa yazılır, arama kapanır.
    func pickSelected(_ point: RoutePoint) {
        if let routePick, var draft = routeDraft {
            routePick.apply(point, to: &draft)
            routeDraft = draft
        }
        routePick = nil
    }

    /// Hedefler kapandıktan sonra açılacak garaj modalı. Aynı anda iki sayfa sunulamaz; garaj, Hedefler kapandığında
    /// (`presentPendingGarage`) açılır.
    private var pendingGarage: GaragePresentation?

    /// Plan sonucunda araç olmadığı için "Araç ekle"ye dokunuldu: Hedefler kapanır, ardından "Araç ekle" açılır.
    func addVehicleFromRoute() {
        pendingGarage = .addVehicle
        closeRoute()
    }

    /// Hedefler kapandı; bekleyen garaj modalı varsa açılır.
    func presentPendingGarage() {
        guard let pendingGarage else { return }
        self.pendingGarage = nil
        garage = pendingGarage
    }

    /// Hedefler kapandı (geri, aşağı çekme): taslak ve haritadaki rota kalkar; kameraya dokunulmaz.
    func closeRoute() {
        routeDraft = nil
        routeLaunch = nil
        routePreview = nil
        routePick = nil
        routeSheetTop = nil
    }

    /// Araç verisinin sürümü. Araç ayarları veya garaj modalı kapanınca artar; ana sayfadaki kart aracı
    /// yeniden yükler.
    private(set) var vehicleRevision = 0

    /// Araçları değiştirebilen bir modal kapandı (X, aşağı çekme, araç seçildi, eklendi veya silindi).
    func vehiclesDidChange() {
        vehicleRevision += 1
    }

    /// Navigasyon araçtan başladı: telefonda açık sayfalar (Hedefler, arama, Kaydedilenler, istasyon, Ayarlar…)
    /// kapanır, navigasyon ekranı ana haritanın üstünde açılır. Bekleyen sayfa açılmaz.
    func closeForDriving() {
        pendingRouteDraft = nil
        pendingGarage = nil
        pendingSignIn = nil
        closeRoute()
        closeStationSheet()
        isGuestPromptPresented = false
        isSearchPresented = false
        isPlanOptionsPresented = false
        isSettingsPresented = false
        isSavedItemsPresented = false
        garage = nil
        placeSave = nil
    }

    /// Çıkış yapıldı veya hesap silindi (K-30): Ayarlar kapanır, karşılamaya dönülür.
    func didSignOut() {
        consentUpdate = nil
        isSettingsPresented = false
        homePath = NavigationPath()
        flow = .welcome
    }

    /// Kayıtlı oturum istem dışı bitti (kullanıcı misafir olarak devam eder): ana haritada kırmızı bildirim.
    func sessionDidEnd() {
        homeToast = .error(String(localized: "session.ended", bundle: .onsarj))
    }

    /// Ana sayfadan açılan garajda araç eklendi: garaj kapanır, ana haritada yeşil "Araç eklendi".
    func vehicleAdded() {
        garage = nil
        homeToast = .success(String(localized: "garage.vehicleAdded", bundle: .onsarj))
    }

    /// - Parameter flow: Açılıştaki akış.
    init(flow: Flow) {
        self.flow = flow
    }

    /// Açılıştaki kayıt/giriş akışı bitti (misafir seçimi, kayıt ya da ad): ana haritaya geçilir; geri dönülemez.
    func completeLaunchFlow() {
        flow = .home
    }
}

/// Ana haritanın yığınına itilen sayfalar.
enum HomeDestination: Hashable {
    /// Misafirin küçük modalda seçtiği kayıt/giriş yolu: telefon sayfası.
    case signIn(SignInIntent)
}

/// Haritanın üstündeki istasyon sayfası.
enum StationSheet: Equatable {
    /// Pinden açılan detay; istasyon `selectedStation`.
    case detail
    /// Şimşekten açılan yakındaki istasyonlar listesi; detaylar listenin içinde itilir.
    case list(StationListOrigin)
    /// Haritada dokunulan yerin (hastane, müze, AVM…) ya da yer araması sonucunun kartı.
    case place(RoutePoint)
}

/// Yer kartının ayrıntı bölümünün durumu (`PlaceDetailsSection.Status`).
enum PlaceDetailsPhase: Equatable {
    /// Eşleşme aranıyor: kart kısa, adın yanında yükleniyor göstergesi.
    case searching
    /// Ayrıntılar gösteriliyor: kart orta boya büyür.
    case shown
    /// Ayrıntı yok (eşleşme yok, hata, bağlantı yok ya da gösterilecek bilgi yok): kart kısa kalır.
    case hidden
}

/// "Araçlarınız" / "Araç ekle" modalının sunumu: hangi sayfayla açıldığı.
enum GaragePresentation: String, Identifiable {
    /// Kartın adı ve okundan: araç listesi.
    case vehicles
    /// Araç yokken kartın "Araç ekle"sinden: markalar.
    case addVehicle

    var id: String { rawValue }
}
