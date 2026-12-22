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
/// **Kaynaklar** (proje sahibinin kararı, 2026-12-19)
/// - Lucide (varsayılan): ince çizgili tek set, `Resources/Media.xcassets/Icons` altında `lucide-<ad>` şablon SVG'leri
///   (lucide-static 1.94.0, ISC). Dolu hali gereken simgelerde `-fill` sürümü vardır. Rengini çevresindeki
///   `foregroundStyle`'dan alır; yazı boyutuyla SF Symbols gibi büyür (`AssetIcon`).
/// - SF Symbols: yalnızca Lucide'da karşılığı olmayan teknik çizimler (şarj soketleri). Her sembolün iOS 17'de var
///   olduğu doğrulanmıştır; yanında ilk çıktığı sürüm yazar.
/// - Tasarımcının renkli SVG'leri (ör. yapay zekâ simgesi) özgün renkleriyle çizilir.
public enum AppIcon: Sendable, Hashable, CaseIterable {
    /// Arama alanı. Lucide `search`
    case search
    /// Seçenekler butonu. Lucide `sliders-horizontal`
    case options
    /// Kaydedilenler (kayıtlı yerler ve planlar) ve "Kaydet". Lucide `bookmark`
    case saved
    /// Kaydedilmiş. Lucide `bookmark-fill`
    case savedSelected
    /// Düzenle (ör. kaydı yeniden adlandır). Lucide `pencil`
    case edit
    /// Kartın seçenekleri (yatay üç nokta). Lucide `ellipsis`
    case more
    /// Silme. Lucide `trash-2`
    case delete
    /// Kayıtlı yerin konumunu değiştirme. Lucide `map-pin-pen`
    case changeLocation
    /// Kaydı açma (ör. planı aç). Lucide `arrow-right`
    case open
    /// Yapay zekâ asistanı. Renkli SVG: `icon-assistant`
    case assistant
    /// Ayarlar (ör. araç ayarları). Lucide `settings`
    case settings
    /// Açılır seçim (ör. araç değiştirme). Lucide `chevron-down`
    case dropdown
    /// Sayfayı kapatma. Lucide `x`
    case close
    /// Metin alanını temizleme. Lucide `circle-x`
    case clearText
    /// Ev adresi. Lucide `house`
    case home
    /// İş adresi. Lucide `briefcase`
    case work
    /// Ekleme. Lucide `plus`
    case add
    /// Azaltma. Lucide `minus`
    case decrease
    /// Geçmiş. Lucide `history`
    case history
    /// Yer, konum önerisi. Lucide `map-pin`
    case place
    /// Şarj istasyonu. Lucide `zap`
    case charger
    /// Bir önceki sayfaya dönme. Lucide `chevron-left`
    case back
    /// Satırın başka bir sayfa veya modal açtığını gösteren ok. Lucide `chevron-right`
    case disclosure
    /// Genel araç (ör. logosu olmayan marka). Lucide `car`
    case vehicle
    /// Listeden kaldırma. Lucide `x`
    case remove
    /// Eklendi, seçildi. Lucide `check`
    case checkmark

    /// Geçiş ücretleri. Lucide `credit-card`
    case avoidTolls
    /// Otoyollar. Lucide `milestone`
    case avoidHighways
    /// Feribotlar ve araba trenleri. Lucide `ship`
    case avoidFerries
    /// Ülke sınırları. Lucide `flag`
    case avoidBorders

    /// Lucide `utensils`
    case categoryRestaurant
    /// Lucide `coffee`
    case categoryCafe
    /// Lucide `mosque`
    case categoryMosque
    /// Lucide `shopping-cart`
    case categoryMarket
    /// Lucide `pill`
    case categoryPharmacy
    /// Lucide `bed-double`
    case categoryHotel
    /// Lucide `banknote`
    case categoryATM

    // Harita düğmeleri: çizgi (dolu olmayan) simgeler. Yalnızca "konumuma dön" durumla yön değiştirir.
    /// Ana menü. Lucide `menu`
    case menu
    /// Yakındaki şarj istasyonları. Lucide `zap`
    case nearbyChargers
    /// Konumuma dön. Lucide `navigation-2`: kamera konumu izlerken sivri uç yukarı bakar, izleme bozulunca
    /// sağ üste döner (`FloatingMapButton.recenterRotation(isFollowing:)`).
    case recenter
    /// Navigasyonda rotanın tamamını göster. Lucide `route`
    case routeOverview

    // Ayarlar listesi: çizgi (dolu olmayan) simgeler.
    /// Araç ayarları. Lucide `car`
    case settingsVehicle
    /// Şarj ayarları (şarj ağları). Lucide `zap`
    case settingsCharging
    /// Rotalama ayarları (plan seçenekleri). Lucide `split`
    case settingsRouting
    /// Ekran ve görünüm. Lucide `monitor-smartphone`
    case settingsDisplay
    /// Hesap. Lucide `circle-user`
    case settingsAccount
    /// Adı henüz girilmemiş kişi rozeti. Lucide `user-round`
    case person
    /// Gizlilik ve veri. Lucide `shield-check`
    case settingsPrivacy
    /// Destek merkezi. Lucide `hand-heart`
    case settingsSupport
    /// Hakkında, bilgi. Lucide `info`
    case about
    /// Oturumu kapatma (çıkış yap). Lucide `log-out`
    case signOut
    /// Satırın uygulamadan çıkıp tarayıcıyı veya iOS Ayarlar'ı açtığını gösterir. Lucide `square-arrow-out-up-right`
    case externalLink

    /// Paylaşma. Lucide `share`
    case share
    /// Panoya kopyalama. Lucide `copy`
    case copy
    /// Çalışma saatleri, zaman bilgisi. Lucide `clock`
    case time
    /// Adres. Lucide `map-pin`
    case address
    /// Yol tarifi. Lucide `navigation-2-fill`
    case directions
    /// Uyarı, kısıtlama. Lucide `triangle-alert`
    case warning
    /// Hata ve uyarı bildirimi (`StatusToast`). Lucide `circle-alert`
    case failure
    /// Başarı bildirimi (`StatusToast`). Lucide `circle-check`
    case success
    /// Puan yıldızı. Lucide `star-fill`
    case rating
    /// Favoriye ekle (boş kalp). Lucide `heart`
    case favorite
    /// Favoride (dolu kalp). Lucide `heart-fill`
    case favoriteSelected

    /// Rotada kullanıcının konumu ("Benim konumum"). Lucide `locate-fixed`
    case currentLocation
    /// Rotada bir yer veya ara durak (iğne). Lucide `map-pin`
    case routeStop
    /// Rotanın hedefi (bayrak). Lucide `flag-fill`
    case routeDestination
    /// Sürükleyerek sıralama tutamacı. Lucide `grip-horizontal`
    case reorder
    /// Rotayı ters çevirme. Lucide `arrow-up-down`
    case reverseRoute
    /// Plan özeti: sürüş süresi. Lucide `car`
    case planDriving
    /// Plan özeti: şarj süresi. Lucide `battery-charging`
    case planCharging
    /// Plan özeti: mesafe. Lucide `route`
    case planDistance
    /// Plan özeti: şarj durağı sayısı; "daha az durak" avantajı. Lucide `plug-zap`
    case planChargeStops
    /// Plan özeti: enerji. Lucide `zap`
    case planEnergy
    /// Plan durak listesi: durakta batarya yüzdesi. Lucide `battery-medium`
    case planBattery
    /// Plan karşılaştırması: enerji tasarrufu. Lucide `leaf`
    case planEnergySaving
    /// Plan karşılaştırması: daha hızlı. Lucide `rabbit`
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

    /// Temassız ödeme. Lucide `nfc`
    case paymentContactless
    /// Kartla ödeme. Lucide `credit-card`
    case paymentCard
    /// Uygulamayla ödeme. Lucide `smartphone`
    case paymentApp
    /// RFID kartıyla ödeme. Lucide `id-card`
    case paymentRFID

    /// Tuvalet. Lucide `toilet`
    case amenityRestroom
    /// Kablosuz internet. Lucide `wifi`
    case amenityWifi
    /// Otopark. Lucide `square-parking`
    case amenityParking
    /// Oyun alanı. Lucide `toy-brick`
    case amenityPlayground
    /// İstasyonda yenilenebilir enerji. Lucide `leaf`
    case greenEnergy

    // Durağı düzenle
    /// Durağın seçenekleri (⋮). Lucide `ellipsis-vertical`
    case stopOptions
    /// Durağı başka bir istasyonla değiştir. Lucide `refresh-cw`
    case replaceStop
    /// İstasyondan kaçın. Lucide `ban`
    case avoidStation
    /// Son değişikliği geri al. Lucide `undo-2`
    case undo
    /// Rotadan sapma. Lucide `corner-up-right`
    case detour
    /// İstasyonun yola göre yönü. Lucide `signpost`
    case roadSide
    /// Planı haritada durak durak gezme. Lucide `map`
    case planMap
    /// Durağı haritada yakından incele. Lucide `zoom-in`
    case inspectStop
    /// Kaydedilecek yeri haritada iğneyle seçme. Lucide `map`
    case chooseOnMap
    /// Navigasyon manevrası: düz devam. Lucide `arrow-up`
    case maneuverStraight
    /// Navigasyon manevrası: hafif sola, sol çıkış. Lucide `arrow-up-left`
    case maneuverSlightLeft
    /// Navigasyon manevrası: hafif sağa, sağ çıkış. Lucide `arrow-up-right`
    case maneuverSlightRight
    /// Navigasyon manevrası: sola dön. Lucide `corner-up-left`
    case maneuverLeft
    /// Navigasyon manevrası: sağa dön. Lucide `corner-up-right`
    case maneuverRight
    /// Navigasyon manevrası: U dönüşü. Lucide `undo-2`
    case maneuverUTurn
    /// Navigasyon manevrası: döner kavşak. Lucide `rotate-ccw`
    case maneuverRoundabout
    /// Navigasyon manevrası: şerit birleşmesi. Lucide `merge`
    case maneuverMerge

    fileprivate enum Source {
        case symbol(String)
        /// Lucide simgesi; asset adı `lucide-<ad>`, şablon olarak çizilir.
        case lucide(String)
        case asset(String, Image.TemplateRenderingMode)
    }

    fileprivate var source: Source {
        switch self {
        case .search: .lucide("search")
        case .options: .lucide("sliders-horizontal")
        case .saved: .lucide("bookmark")
        case .savedSelected: .lucide("bookmark-fill")
        case .edit: .lucide("pencil")
        case .more: .lucide("ellipsis")
        case .delete: .lucide("trash-2")
        case .changeLocation: .lucide("map-pin-pen")
        case .open: .lucide("arrow-right")
        case .assistant: .asset("icon-assistant", .original)
        case .settings: .lucide("settings")
        case .dropdown: .lucide("chevron-down")
        case .close: .lucide("x")
        case .clearText: .lucide("circle-x")
        case .home: .lucide("house")
        case .work: .lucide("briefcase")
        case .add: .lucide("plus")
        case .decrease: .lucide("minus")
        case .history: .lucide("history")
        case .place: .lucide("map-pin")
        case .charger: .lucide("zap")
        case .back: .lucide("chevron-left")
        case .disclosure: .lucide("chevron-right")
        case .vehicle: .lucide("car")
        case .remove: .lucide("x")
        case .checkmark: .lucide("check")
        case .avoidTolls: .lucide("credit-card")
        case .avoidHighways: .lucide("milestone")
        case .avoidFerries: .lucide("ship")
        case .avoidBorders: .lucide("flag")
        case .categoryRestaurant: .lucide("utensils")
        case .categoryCafe: .lucide("coffee")
        case .categoryMosque: .lucide("mosque")
        case .categoryMarket: .lucide("shopping-cart")
        case .categoryPharmacy: .lucide("pill")
        case .categoryHotel: .lucide("bed-double")
        case .categoryATM: .lucide("banknote")
        case .menu: .lucide("menu")
        case .nearbyChargers: .lucide("zap")
        case .recenter: .lucide("navigation-2")
        case .routeOverview: .lucide("route")
        case .settingsVehicle: .lucide("car")
        case .settingsCharging: .lucide("zap")
        case .settingsRouting: .lucide("split")
        case .settingsDisplay: .lucide("monitor-smartphone")
        case .settingsAccount: .lucide("circle-user")
        case .person: .lucide("user-round")
        case .settingsPrivacy: .lucide("shield-check")
        case .settingsSupport: .lucide("hand-heart")
        case .about: .lucide("info")
        case .signOut: .lucide("log-out")
        case .externalLink: .lucide("square-arrow-out-up-right")
        case .share: .lucide("share")
        case .copy: .lucide("copy")
        case .time: .lucide("clock")
        case .address: .lucide("map-pin")
        case .directions: .lucide("navigation-2-fill")
        case .warning: .lucide("triangle-alert")
        case .failure: .lucide("circle-alert")
        case .success: .lucide("circle-check")
        case .rating: .lucide("star-fill")
        case .favorite: .lucide("heart")
        case .favoriteSelected: .lucide("heart-fill")
        case .currentLocation: .lucide("locate-fixed")
        case .routeStop: .lucide("map-pin")
        case .routeDestination: .lucide("flag-fill")
        case .reorder: .lucide("grip-horizontal")
        case .reverseRoute: .lucide("arrow-up-down")
        case .planDriving: .lucide("car")
        case .planCharging: .lucide("battery-charging")
        case .planDistance: .lucide("route")
        case .planChargeStops: .lucide("plug-zap")
        case .planEnergy: .lucide("zap")
        case .planBattery: .lucide("battery-medium")
        case .planEnergySaving: .lucide("leaf")
        case .planFaster: .lucide("rabbit")
        case .connectorType1: .symbol("ev.plug.ac.type.1")
        case .connectorType2: .symbol("ev.plug.ac.type.2")
        case .connectorCCS1: .symbol("ev.plug.dc.ccs1")
        case .connectorCCS2: .symbol("ev.plug.dc.ccs2")
        case .connectorCHAdeMO: .symbol("ev.plug.dc.chademo")
        case .connectorNACS: .symbol("ev.plug.dc.nacs")
        case .paymentContactless: .lucide("nfc")
        case .paymentCard: .lucide("credit-card")
        case .paymentApp: .lucide("smartphone")
        case .paymentRFID: .lucide("id-card")
        case .amenityRestroom: .lucide("toilet")
        case .amenityWifi: .lucide("wifi")
        case .amenityParking: .lucide("square-parking")
        case .amenityPlayground: .lucide("toy-brick")
        case .greenEnergy: .lucide("leaf")
        case .stopOptions: .lucide("ellipsis-vertical")
        case .replaceStop: .lucide("refresh-cw")
        case .avoidStation: .lucide("ban")
        case .undo: .lucide("undo-2")
        case .detour: .lucide("corner-up-right")
        case .roadSide: .lucide("signpost")
        case .planMap: .lucide("map")
        case .chooseOnMap: .lucide("map")
        case .inspectStop: .lucide("zoom-in")
        case .maneuverStraight: .lucide("arrow-up")
        case .maneuverSlightLeft: .lucide("arrow-up-left")
        case .maneuverSlightRight: .lucide("arrow-up-right")
        case .maneuverLeft: .lucide("corner-up-left")
        case .maneuverRight: .lucide("corner-up-right")
        case .maneuverUTurn: .lucide("undo-2")
        case .maneuverRoundabout: .lucide("rotate-ccw")
        case .maneuverMerge: .lucide("merge")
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
        case .lucide(let name):
            Image("lucide-\(name)", bundle: .module).renderingMode(.template)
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
        case .lucide(let name):
            AssetIcon(name: "lucide-\(name)", renderingMode: .template)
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
