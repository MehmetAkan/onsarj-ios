import SwiftUI

/// Uygulamanın simgeleri (CLAUDE.md 6.9).
///
/// Ekranlar simgeyi **anlamıyla** çağırır (`AppIcon.search`), kaynağıyla değil.
/// `Image(systemName:)` veya asset adı ekranlarda yazılmaz; kaynak değişirse yalnızca bu
/// dosya değişir.
///
/// Simge bir görünümdür; metin gibi çevresindeki yazı tipiyle boyutlanır:
///
/// ```swift
/// Label { Text("home.action.options", bundle: .onsarj) } icon: { AppIcon.options }
///     .font(Typography.buttonSmall)
/// ```
///
/// **Kaynaklar** (proje sahibinin kararı, 2026-12-22; önceki varsayılan Lucide'dı)
/// - Tabler (varsayılan): ince çizgili set, `Resources/Media.xcassets/Tabler` altında `tabler-<ad>` şablon SVG'leri
///   (@tabler/icons 3.61.0, MIT). Çizgi (outline) hali kullanılır; dolu hali gereken simgelerde `-filled` sürümü
///   vardır. Rengini çevresindeki `foregroundStyle`'dan alır; yazı boyutuyla SF Symbols gibi büyür (`AssetIcon`).
/// - SF Symbols: yalnızca Tabler'da karşılığı olmayan teknik çizimler (şarj soketleri). Her sembolün iOS 17'de var
///   olduğu doğrulanmıştır; yanında ilk çıktığı sürüm yazar.
/// - Tasarımcının renkli SVG'leri (ör. yapay zekâ simgesi) özgün renkleriyle çizilir.
public enum AppIcon: Sendable, Hashable, CaseIterable {
    /// Arama alanı. Tabler `search`
    case search
    /// Seçenekler butonu. Tabler `adjustments-horizontal`
    case options
    /// Kaydedilenler (kayıtlı yerler ve planlar) ve "Kaydet". Tabler `bookmarks`
    case saved
    /// Kaydedilmiş; navigasyonun alt menüsünde Kaydedilenler. Tabler `bookmarks` (dolu)
    case savedSelected
    /// Kaydedilenler'deki "Kayıtlı planlar" sekmesi. Tabler `heart`
    case savedPlansTab
    /// Düzenle (ör. kaydı yeniden adlandır). Tabler `pencil`
    case edit
    /// Kartın seçenekleri (yatay üç nokta). Tabler `dots`
    case more
    /// Silme. Tabler `trash`
    case delete
    /// Kayıtlı yerin konumunu değiştirme. Tabler `map-pin-cog`
    case changeLocation
    /// Kaydı açma (ör. planı aç). Tabler `arrow-right`
    case open
    /// Yapay zekâ asistanı. Renkli SVG: `icon-assistant`
    case assistant
    /// Ayarlar (ör. araç ayarları). Tabler `settings`
    case settings
    /// Açılır seçim (ör. araç değiştirme). Tabler `chevron-down`
    case dropdown
    /// Sayfayı kapatma. Tabler `x`
    case close
    /// Metin alanını temizleme. Tabler `circle-x`
    case clearText
    /// Ev adresi. Tabler `smart-home`
    case home
    /// İş adresi. Tabler `briefcase`
    case work
    /// Ekleme. Tabler `plus`
    case add
    /// Azaltma. Tabler `minus`
    case decrease
    /// Geçmiş. Tabler `history`
    case history
    /// Yer, konum önerisi. Tabler `map-pin`
    case place
    /// Şarj istasyonu. Tabler `bolt`
    case charger
    /// Haritada logosu olmayan istasyonun pini. Tabler `bolt` (dolu)
    case mapPinCharger
    /// Bir önceki sayfaya dönme. Tabler `chevron-left`
    case back
    /// Satırın başka bir sayfa veya modal açtığını gösteren ok. Tabler `chevron-right`
    case disclosure
    /// Genel araç (ör. logosu olmayan marka). Tabler `car`
    case vehicle
    /// Listeden kaldırma. Tabler `x`
    case remove
    /// Eklendi, seçildi. Tabler `check`
    case checkmark

    /// Geçiş ücretleri. Tabler `credit-card`
    case avoidTolls
    /// Otoyollar. Tabler `road`
    case avoidHighways
    /// Feribotlar ve araba trenleri. Tabler `ship`
    case avoidFerries
    /// Ülke sınırları. Tabler `flag`
    case avoidBorders
    /// Toprak (asfaltsız) yollar. Tabler `tractor`
    case avoidUnpaved

    /// Tabler `tools-kitchen-2`
    case categoryRestaurant
    /// Tabler `coffee`
    case categoryCafe
    /// Tabler `building-mosque`
    case categoryMosque
    /// Tabler `shopping-cart`
    case categoryMarket
    /// Tabler `pill`
    case categoryPharmacy
    /// Tabler `bed`
    case categoryHotel
    /// Tabler `cash`
    case categoryATM
    /// Tabler `gas-station`
    case categoryFuel
    // Arama sayfasının kategori ızgarası: aynı simgelerin ince (1.5) çizgili kopyaları; büyük çizildikleri için
    // varsayılan (2) çizgi kalın duruyor. Yalnızca o ızgarada kullanılır.
    /// Tabler `building-mosque`, 1.5 çizgi
    case categoryMosqueThin
    /// Tabler `tools-kitchen-2`, 1.5 çizgi
    case categoryRestaurantThin
    /// Tabler `coffee`, 1.5 çizgi
    case categoryCafeThin
    /// Tabler `shopping-cart`, 1.5 çizgi
    case categoryMarketThin
    /// Tabler `pill`, 1.5 çizgi
    case categoryPharmacyThin
    /// Tabler `cash`, 1.5 çizgi
    case categoryATMThin
    /// Tabler `bed`, 1.5 çizgi
    case categoryHotelThin
    /// Tabler `gas-station`, 1.5 çizgi
    case categoryFuelThin

    // Harita düğmeleri: dolu simgeler (proje sahibi, 2026-12-22). Çizgiden oluşan simgelerin (menü, artı, eksi,
    // kapat) Tabler'da ayrı dolu hali yoktur; çizgi halleri kullanılır. Yalnızca "konumuma dön" durumla yön değiştirir.
    /// Ana menü. Tabler `menu-2`
    case menu
    /// Yakındaki şarj istasyonları. Tabler `bolt` (dolu)
    case nearbyChargers
    /// Konumuma dön. Tabler `navigation` (dolu): kamera konumu izlerken sivri uç yukarı bakar, izleme bozulunca
    /// sağ üste döner (`FloatingMapButton.recenterRotation(isFollowing:)`).
    case recenter

    /// Harita yakınlaştırma ("+"). Tabler `plus`, çizgisi kalınlaştırılmış (2 → 2,5; proje sahibi, 2026-12-23)
    case zoomIn
    /// Harita uzaklaştırma ("−"). Tabler `minus`, çizgisi kalınlaştırılmış (2 → 2,5)
    case zoomOut
    /// Navigasyonda rotanın tamamını göster. Tabler `route`
    case routeOverview
    /// Haritayı kaydırma kipi (araç ekranı). Tabler `arrows-move`
    case panMap

    // Ayarlar listesi: çizgi (dolu olmayan) simgeler.
    /// Araç ayarları. Tabler `car`
    case settingsVehicle
    /// Şarj ayarları (şarj ağları). Tabler `bolt`
    case settingsCharging
    /// Rotalama ayarları (plan seçenekleri). Tabler `arrow-fork`
    case settingsRouting
    /// Ekran ve görünüm. Tabler `devices`
    case settingsDisplay
    /// Hesap. Tabler `user-circle`
    case settingsAccount
    /// Adı henüz girilmemiş kişi rozeti. Tabler `user`
    case person
    /// Gizlilik ve veri. Tabler `shield-check`
    case settingsPrivacy
    /// Destek merkezi. Tabler `heart-handshake`
    case settingsSupport
    /// Hakkında, bilgi. Tabler `info-circle`
    case about
    /// Oturumu kapatma (çıkış yap). Tabler `logout`
    case signOut
    /// Satırın uygulamadan çıkıp tarayıcıyı veya iOS Ayarlar'ı açtığını gösterir. Tabler `external-link`
    case externalLink

    /// Paylaşma. Tabler `share-2`
    case share
    /// Panoya kopyalama. Tabler `copy`
    case copy
    /// Çalışma saatleri, zaman bilgisi. Tabler `clock`
    case time
    /// Adres. Tabler `map-pin`
    case address
    /// Telefon numarası (aranabilir). Tabler `phone`
    case phone
    /// Web sitesi. Tabler `world`
    case website
    /// Yol tarifi. Tabler `navigation` (dolu)
    case directions
    /// Uyarı, kısıtlama. Tabler `alert-triangle`
    case warning
    /// Hata ve uyarı bildirimi (`StatusToast`). Tabler `alert-circle`
    case failure
    /// Başarı bildirimi (`StatusToast`). Tabler `circle-check`
    case success
    /// Puan yıldızı. Tabler `star` (dolu)
    case rating
    /// Favoriye ekle (boş kalp). Tabler `heart`
    case favorite
    /// Favoride (dolu kalp). Tabler `heart` (dolu)
    case favoriteSelected

    /// Rotada kullanıcının konumu ("Benim konumum"). Tabler `current-location`
    case currentLocation
    /// Rotada bir yer veya ara durak (iğne). Tabler `map-pin`
    case routeStop
    /// Rotanın hedefi (bayrak). Tabler `flag` (dolu)
    case routeDestination
    /// Sürükleyerek sıralama tutamacı. Tabler `grip-horizontal`
    case reorder
    /// Rotayı ters çevirme. Tabler `arrows-down-up`
    case reverseRoute
    /// Plan özeti: sürüş süresi. Tabler `car`
    case planDriving
    /// Plan özeti: şarj süresi. Tabler `battery-charging`
    case planCharging
    /// Plan özeti: mesafe. Tabler `route`
    case planDistance
    /// Plan özeti: şarj durağı sayısı; "daha az durak" avantajı. Tabler `charging-pile`
    case planChargeStops
    /// Plan özeti: enerji. Tabler `bolt`
    case planEnergy
    /// Plan durak listesi: durakta batarya yüzdesi. Tabler `battery-2`
    case planBattery
    /// Plan karşılaştırması: enerji tasarrufu. Tabler `leaf`
    case planEnergySaving
    /// Plan karşılaştırması: daha hızlı. Tabler `rocket`
    case planFaster

    /// Type 1 soketi. `ev.plug.ac.type.1` (iOS 17)
    case connectorType1
    /// Type 2 soketi. `ev.plug.ac.type.2` (iOS 17)
    case connectorType2
    /// CCS1 soketi. `ev.plug.dc.ccs1` (iOS 17)
    case connectorCCS1
    /// CCS2 soketi. `ev.plug.dc.ccs2` (iOS 17)
    case connectorCCS2
    /// CHAdeMO soketi. `ev.plug.dc.chademo` (iOS 17)
    case connectorCHAdeMO
    /// NACS soketi. `ev.plug.dc.nacs` (iOS 17)
    case connectorNACS

    /// Temassız ödeme. Tabler `nfc`
    case paymentContactless
    /// Kartla ödeme. Tabler `credit-card`
    case paymentCard
    /// Uygulamayla ödeme. Tabler `device-mobile`
    case paymentApp
    /// RFID kartıyla ödeme. Tabler `id`
    case paymentRFID

    /// Tuvalet. Tabler `toilet-paper`
    case amenityRestroom
    /// Kablosuz internet. Tabler `wifi`
    case amenityWifi
    /// Otopark. Tabler `parking`
    case amenityParking
    /// Oyun alanı. Tabler `horse-toy`
    case amenityPlayground
    /// İstasyonda yenilenebilir enerji. Tabler `leaf`
    case greenEnergy

    // Durağı düzenle
    /// Durağın seçenekleri (⋮). Tabler `dots-vertical`
    case stopOptions
    /// Durağı başka bir istasyonla değiştir. Tabler `refresh`
    case replaceStop
    /// İstasyondan kaçın. Tabler `ban`
    case avoidStation
    /// Son değişikliği geri al. Tabler `arrow-back-up`
    case undo
    /// Rotadan sapma. Tabler `corner-up-right`
    case detour
    /// İstasyonun yola göre yönü. Tabler `sign-right`
    case roadSide
    /// Planı haritada durak durak gezme. Tabler `map`
    case planMap
    /// Durağı haritada yakından incele. Tabler `zoom-in`
    case inspectStop
    /// Kaydedilecek yeri haritada iğneyle seçme. Tabler `map`
    case chooseOnMap
    // Sorun bildirme türleri
    /// Cihaz çalışmıyor. Tabler `circle-x`
    case reportOutOfService
    /// İstasyona erişilemiyor (kapalı kapı, dolu park yeri). Tabler `ban`
    case reportAccessProblem
    /// İstasyonun bilgileri yanlış. Tabler `info-circle`
    case reportWrongInfo
    /// İstasyonun konumu yanlış. Tabler `map-pin`
    case reportWrongLocation
    /// Başka bir sorun. Tabler `dots`
    case reportOther
    /// Navigasyon manevrası: düz devam. Tabler `arrow-up`
    case maneuverStraight
    /// Navigasyon manevrası: hafif sola, sol çıkış. Tabler `arrow-bear-left`
    case maneuverSlightLeft
    /// Navigasyon manevrası: hafif sağa, sağ çıkış. Tabler `arrow-bear-right`
    case maneuverSlightRight
    /// Navigasyon manevrası: sola dön. Tabler `corner-up-left`
    case maneuverLeft
    /// Navigasyon manevrası: sağa dön. Tabler `corner-up-right`
    case maneuverRight
    /// Navigasyon manevrası: U dönüşü. Tabler `u-turn-left`
    case maneuverUTurn
    /// Navigasyon manevrası: döner kavşak. Tabler `arrow-rotary-straight`
    case maneuverRoundabout
    /// Navigasyon manevrası: şerit birleşmesi. Tabler `arrow-merge`
    case maneuverMerge

    fileprivate enum Source {
        case symbol(String)
        /// Tabler simgesi; asset adı `tabler-<ad>`, şablon olarak çizilir.
        case tabler(String)
        case asset(String, Image.TemplateRenderingMode)
    }

    fileprivate var source: Source {
        switch self {
        case .search: .tabler("search")
        case .options: .tabler("adjustments-horizontal")
        case .saved: .tabler("bookmarks")
        case .savedSelected: .tabler("bookmarks-filled")
        case .savedPlansTab: .tabler("heart")
        case .edit: .tabler("pencil")
        case .more: .tabler("dots")
        case .delete: .tabler("trash")
        case .changeLocation: .tabler("map-pin-cog")
        case .open: .tabler("arrow-right")
        case .assistant: .asset("icon-assistant", .original)
        case .settings: .tabler("settings")
        case .dropdown: .tabler("chevron-down")
        case .close: .tabler("x")
        case .clearText: .tabler("circle-x")
        case .home: .tabler("smart-home")
        case .work: .tabler("briefcase")
        case .add: .tabler("plus")
        case .decrease: .tabler("minus")
        case .history: .tabler("history")
        case .place: .tabler("map-pin")
        case .charger: .tabler("bolt")
        case .mapPinCharger: .tabler("bolt-filled")
        case .back: .tabler("chevron-left")
        case .disclosure: .tabler("chevron-right")
        case .vehicle: .tabler("car")
        case .remove: .tabler("x")
        case .checkmark: .tabler("check")
        case .avoidTolls: .tabler("credit-card")
        case .avoidHighways: .tabler("road")
        case .avoidFerries: .tabler("ship")
        case .avoidBorders: .tabler("flag")
        case .avoidUnpaved: .tabler("tractor")
        case .categoryRestaurant: .tabler("tools-kitchen-2")
        case .categoryCafe: .tabler("coffee")
        case .categoryMosque: .tabler("building-mosque")
        case .categoryMarket: .tabler("shopping-cart")
        case .categoryPharmacy: .tabler("pill")
        case .categoryHotel: .tabler("bed")
        case .categoryATM: .tabler("cash")
        case .categoryFuel: .tabler("gas-station")
        case .categoryMosqueThin: .tabler("building-mosque-thin")
        case .categoryRestaurantThin: .tabler("tools-kitchen-2-thin")
        case .categoryCafeThin: .tabler("coffee-thin")
        case .categoryMarketThin: .tabler("shopping-cart-thin")
        case .categoryPharmacyThin: .tabler("pill-thin")
        case .categoryATMThin: .tabler("cash-thin")
        case .categoryHotelThin: .tabler("bed-thin")
        case .categoryFuelThin: .tabler("gas-station-thin")
        case .menu: .tabler("menu-2")
        case .nearbyChargers: .tabler("bolt-filled")
        case .recenter: .tabler("navigation-filled")
        case .zoomIn: .tabler("plus-bold")
        case .zoomOut: .tabler("minus-bold")
        case .routeOverview: .tabler("route")
        case .panMap: .tabler("arrows-move")
        case .settingsVehicle: .tabler("car")
        case .settingsCharging: .tabler("bolt")
        case .settingsRouting: .tabler("arrow-fork")
        case .settingsDisplay: .tabler("devices")
        case .settingsAccount: .tabler("user-circle")
        case .person: .tabler("user")
        case .settingsPrivacy: .tabler("shield-check")
        case .settingsSupport: .tabler("heart-handshake")
        case .about: .tabler("info-circle")
        case .signOut: .tabler("logout")
        case .externalLink: .tabler("external-link")
        case .share: .tabler("share-2")
        case .copy: .tabler("copy")
        case .time: .tabler("clock")
        case .address: .tabler("map-pin")
        case .phone: .tabler("phone")
        case .website: .tabler("world")
        case .directions: .tabler("navigation-filled")
        case .warning: .tabler("alert-triangle")
        case .failure: .tabler("alert-circle")
        case .success: .tabler("circle-check")
        case .rating: .tabler("star-filled")
        case .favorite: .tabler("heart")
        case .favoriteSelected: .tabler("heart-filled")
        case .currentLocation: .tabler("current-location")
        case .routeStop: .tabler("map-pin")
        case .routeDestination: .tabler("flag-filled")
        case .reorder: .tabler("grip-horizontal")
        case .reverseRoute: .tabler("arrows-down-up")
        case .planDriving: .tabler("car")
        case .planCharging: .tabler("battery-charging")
        case .planDistance: .tabler("route")
        case .planChargeStops: .tabler("charging-pile")
        case .planEnergy: .tabler("bolt")
        case .planBattery: .tabler("battery-2")
        case .planEnergySaving: .tabler("leaf")
        case .planFaster: .tabler("rocket")
        case .connectorType1: .symbol("ev.plug.ac.type.1")
        case .connectorType2: .symbol("ev.plug.ac.type.2")
        case .connectorCCS1: .symbol("ev.plug.dc.ccs1")
        case .connectorCCS2: .symbol("ev.plug.dc.ccs2")
        case .connectorCHAdeMO: .symbol("ev.plug.dc.chademo")
        case .connectorNACS: .symbol("ev.plug.dc.nacs")
        case .paymentContactless: .tabler("nfc")
        case .paymentCard: .tabler("credit-card")
        case .paymentApp: .tabler("device-mobile")
        case .paymentRFID: .tabler("id")
        case .amenityRestroom: .tabler("toilet-paper")
        case .amenityWifi: .tabler("wifi")
        case .amenityParking: .tabler("parking")
        case .amenityPlayground: .tabler("horse-toy")
        case .greenEnergy: .tabler("leaf")
        case .stopOptions: .tabler("dots-vertical")
        case .replaceStop: .tabler("refresh")
        case .avoidStation: .tabler("ban")
        case .reportOutOfService: .tabler("circle-x")
        case .reportAccessProblem: .tabler("ban")
        case .reportWrongInfo: .tabler("info-circle")
        case .reportWrongLocation: .tabler("map-pin")
        case .reportOther: .tabler("dots")
        case .undo: .tabler("arrow-back-up")
        case .detour: .tabler("corner-up-right")
        case .roadSide: .tabler("sign-right")
        case .planMap: .tabler("map")
        case .chooseOnMap: .tabler("map")
        case .inspectStop: .tabler("zoom-in")
        case .maneuverStraight: .tabler("arrow-up")
        case .maneuverSlightLeft: .tabler("arrow-bear-left")
        case .maneuverSlightRight: .tabler("arrow-bear-right")
        case .maneuverLeft: .tabler("corner-up-left")
        case .maneuverRight: .tabler("corner-up-right")
        case .maneuverUTurn: .tabler("u-turn-left")
        case .maneuverRoundabout: .tabler("arrow-rotary-straight")
        case .maneuverMerge: .tabler("arrow-merge")
        }
    }
}

extension AppIcon {
    /// Simgenin `Image` hali. Sistem menüsü (`Menu`) öğenin simgesini yalnızca `Image` olarak tanır; başka bir görünüm
    /// verilirse öğeyi barındırılmış görünüm olarak çizer ve öğenin VoiceOver etiketi kaybolur (iOS 27'de ölçüldü).
    public var image: Image {
        switch source {
        case .symbol(let name):
            Image(systemName: name)
        case .tabler(let name):
            Image("tabler-\(name)", bundle: .module).renderingMode(.template)
        case .asset(let name, let renderingMode):
            Image(name, bundle: .module).renderingMode(renderingMode)
        }
    }
}

extension AppIcon: View {
    public var body: some View {
        switch source {
        case .symbol(let name):
            Image(systemName: name)
                .accessibilityHidden(true)
        case .tabler(let name):
            AssetIcon(name: "tabler-\(name)", renderingMode: .template)
        case .asset(let name, let renderingMode):
            AssetIcon(name: name, renderingMode: renderingMode)
        }
    }
}

/// SVG simgeyi bir SF Symbol'ün kutusuna yerleştirir.
///
/// Asset kataloğundaki görsel kendi doğal boyutunda çizilir ve yazı boyutuyla büyümez.
/// SF Symbols ise yazı tipiyle ölçeklenir ve metnin taban çizgisine oturur. Görünmez bir
/// referans sembol yerleştirilip SVG onun kutusuna sığdırıldığında özel simgeler de
/// SF Symbols gibi davranır: aynı boyut, aynı hizalama, Dynamic Type ile birlikte büyüme.
private struct AssetIcon: View {
    /// Kutusu ölçü olarak kullanılan sembol; kare simgelerin kapladığı alanı verir.
    private static let sizingReference = "circle"

    let name: String
    let renderingMode: Image.TemplateRenderingMode

    var body: some View {
        Image(systemName: Self.sizingReference)
            .hidden()
            .overlay {
                Image(name, bundle: .module)
                    .renderingMode(renderingMode)
                    .resizable()
                    .scaledToFit()
            }
            .accessibilityHidden(true)
    }
}
