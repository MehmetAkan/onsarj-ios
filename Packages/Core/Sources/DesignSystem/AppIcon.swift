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
/// **Kaynaklar**
/// - SF Symbols (varsayılan). Her sembolün iOS 17'de var olduğu doğrulanmıştır; yanında
///   ilk çıktığı sürüm yazar.
/// - Tasarımcının SVG'leri (`Resources/Media.xcassets`). Tek renkli olanlar şablon olarak
///   çizilir ve rengini çevresindeki `foregroundStyle`'dan alır; renkli olanlar özgün
///   renkleriyle çizilir.
public enum AppIcon: Sendable, Hashable {
    /// Arama alanı. `magnifyingglass` (iOS 13)
    case search
    /// Seçenekler butonu. `slider.horizontal.3` (iOS 13)
    case options
    /// Kayıtlı planlar butonu. `heart` (iOS 13)
    case savedPlans
    /// Yapay zekâ asistanı. Renkli SVG: `icon-assistant`
    case assistant
    /// Ayarlar (ör. araç ayarları). `gearshape` (iOS 14)
    case settings
    /// Açılır seçim (ör. araç değiştirme). `chevron.down` (iOS 13)
    case dropdown
    /// Sayfayı kapatma. `xmark` (iOS 13)
    case close
    /// Metin alanını temizleme. `xmark.circle.fill` (iOS 13)
    case clearText
    /// Ev adresi. `house.fill` (iOS 13)
    case home
    /// İş adresi. `briefcase.fill` (iOS 13)
    case work
    /// Ekleme. `plus` (iOS 13)
    case add
    /// Geçmiş. `clock.arrow.circlepath` (iOS 14)
    case history
    /// Yer, konum önerisi. `mappin.and.ellipse` (iOS 14)
    case place
    /// Şarj istasyonu. `bolt.fill` (iOS 13)
    case charger
    /// Bir önceki sayfaya dönme. `chevron.left` (iOS 13)
    case back
    /// Satırın başka bir sayfa veya modal açtığını gösteren ok. `chevron.right` (iOS 13)
    case disclosure
    /// Genel araç (ör. logosu olmayan marka). `car.fill` (iOS 13)
    case vehicle
    /// Listeden kaldırma. `xmark` (iOS 13)
    case remove
    /// Eklendi, seçildi. `checkmark` (iOS 13)
    case checkmark

    /// Geçiş ücretleri. `creditcard` (iOS 13)
    case avoidTolls
    /// Otoyollar. `road.lanes` (iOS 16)
    case avoidHighways
    /// Feribotlar ve araba trenleri. `ferry` (iOS 16)
    case avoidFerries
    /// Ülke sınırları. `flag` (iOS 13)
    case avoidBorders

    /// `fork.knife` (iOS 15)
    case categoryRestaurant
    /// `cup.and.saucer` (iOS 15)
    case categoryCafe
    /// Tek renkli SVG: `icon-category-mosque`. SF Symbols'ta cami simgesi yok.
    case categoryMosque
    /// `cart` (iOS 13)
    case categoryMarket
    /// `cross.case` (iOS 14)
    case categoryPharmacy
    /// `bed.double` (iOS 13)
    case categoryHotel
    /// `banknote` (iOS 14)
    case categoryATM

    // Harita düğmeleri: çizgi (dolu olmayan) simgeler; dokununca veya durum değişince değişmez.
    /// Ana menü. `line.3.horizontal` (iOS 15)
    case menu
    /// Yakındaki şarj istasyonları. `bolt` (iOS 13)
    case nearbyChargers
    /// Konumuma dön; kamera konumu izlerken de aynı simge. `scope` (iOS 13)
    case recenter

    // Ayarlar listesi: çizgi (dolu olmayan) simgeler.
    /// Araç ayarları. `car` (iOS 13)
    case settingsVehicle
    /// Şarj ayarları (şarj ağları). `bolt` (iOS 13)
    case settingsCharging
    /// Rotalama ayarları (plan seçenekleri). `arrow.triangle.branch` (iOS 14)
    case settingsRouting
    /// Ekran ve görünüm. `laptopcomputer.and.iphone` (iOS 14)
    case settingsDisplay
    /// Hesap. `person.crop.circle` (iOS 13)
    case settingsAccount
    /// Gizlilik ve veri. `checkmark.shield` (iOS 13)
    case settingsPrivacy
    /// Destek merkezi. `questionmark.circle` (iOS 13)
    case settingsSupport
    /// Hakkında, bilgi. `info.circle` (iOS 13)
    case about
    /// Satırın uygulamadan çıkıp tarayıcıyı veya iOS Ayarlar'ı açtığını gösterir. `arrow.up.right.square` (iOS 13)
    case externalLink

    /// Paylaşma. `square.and.arrow.up` (iOS 13)
    case share
    /// Panoya kopyalama. `doc.on.doc` (iOS 13)
    case copy
    /// Çalışma saatleri, zaman bilgisi. `clock` (iOS 13)
    case time
    /// Adres. `mappin` (iOS 13)
    case address
    /// Yol tarifi. `location.north.fill` (iOS 13)
    case directions
    /// Uyarı, kısıtlama. `exclamationmark.triangle` (iOS 13)
    case warning
    /// Hata ve uyarı bildirimi (`StatusToast`). `exclamationmark.triangle.fill` (iOS 13)
    case failure
    /// Başarı bildirimi (`StatusToast`). `checkmark.circle.fill` (iOS 13)
    case success
    /// Puan yıldızı. `star.fill` (iOS 13)
    case rating
    /// Favoriye ekle (boş kalp). `heart` (iOS 13)
    case favorite
    /// Favoride (dolu kalp). `heart.fill` (iOS 13)
    case favoriteSelected

    /// Rotada kullanıcının konumu ("Benim konumum"). `scope` (iOS 13)
    case currentLocation
    /// Rotada bir yer veya ara durak (iğne). `mappin` (iOS 13)
    case routeStop
    /// Rotanın hedefi (bayrak). `flag.fill` (iOS 13)
    case routeDestination
    /// Sürükleyerek sıralama tutamacı. `line.3.horizontal` (iOS 15)
    case reorder
    /// Rotayı ters çevirme. `arrow.up.arrow.down` (iOS 13)
    case reverseRoute
    /// Plan özeti: sürüş süresi. `car` (iOS 13.1)
    case planDriving
    /// Plan özeti: şarj süresi. `battery.100.bolt` (iOS 14)
    case planCharging
    /// Plan özeti: mesafe. `point.topleft.down.to.point.bottomright.curvepath` (iOS 17)
    case planDistance
    /// Plan özeti: şarj durağı sayısı; "daha az durak" avantajı. `ev.charger` (iOS 17)
    case planChargeStops
    /// Plan özeti: enerji. `bolt` (iOS 13)
    case planEnergy
    /// Plan durak listesi: durakta batarya yüzdesi. `battery.50` (iOS 13)
    case planBattery
    /// Plan karşılaştırması: enerji tasarrufu. `leaf` (iOS 14)
    case planEnergySaving
    /// Plan karşılaştırması: daha hızlı. `hare` (iOS 13)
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

    /// Temassız ödeme. `wave.3.right.circle` (iOS 14)
    case paymentContactless
    /// Kartla ödeme. `creditcard` (iOS 13)
    case paymentCard
    /// Uygulamayla ödeme. `iphone` (iOS 14)
    case paymentApp
    /// RFID kartıyla ödeme. `person.text.rectangle` (iOS 15)
    case paymentRFID

    /// Tuvalet. `toilet` (iOS 16)
    case amenityRestroom
    /// Kablosuz internet. `wifi` (iOS 13)
    case amenityWifi
    /// Otopark. `parkingsign` (iOS 15)
    case amenityParking
    /// Oyun alanı. `figure.play` (iOS 16)
    case amenityPlayground
    /// İstasyonda yenilenebilir enerji. `leaf` (iOS 14)
    case greenEnergy

    // Durağı düzenle
    /// Durağın seçenekleri (⋮). `ellipsis` (iOS 13), dikey çizilir; dikey sembol iOS 17'de yok.
    case stopOptions
    /// Durağı başka bir istasyonla değiştir. `arrow.triangle.2.circlepath` (iOS 14)
    case replaceStop
    /// İstasyondan kaçın. `nosign` (iOS 13)
    case avoidStation
    /// Son değişikliği geri al. `arrow.uturn.backward` (iOS 14)
    case undo
    /// Rotadan sapma. `arrow.turn.up.right` (iOS 13)
    case detour
    /// İstasyonun yola göre yönü. `arrow.triangle.turn.up.right.diamond` (iOS 14)
    case roadSide
    /// Planı haritada durak durak gezme. `map` (iOS 13)
    case planMap
    /// Durağı haritada yakından incele. `plus.magnifyingglass` (iOS 13)
    case inspectStop

    fileprivate enum Source {
        case symbol(String)
        /// Sembol, verilen açıyla döndürülmüş.
        case rotatedSymbol(String, degrees: Double)
        case asset(String, Image.TemplateRenderingMode)
    }

    fileprivate var source: Source {
        switch self {
        case .search: .symbol("magnifyingglass")
        case .options: .symbol("slider.horizontal.3")
        case .savedPlans: .symbol("heart")
        case .assistant: .asset("icon-assistant", .original)
        case .settings: .symbol("gearshape")
        case .dropdown: .symbol("chevron.down")
        case .close: .symbol("xmark")
        case .clearText: .symbol("xmark.circle.fill")
        case .home: .symbol("house.fill")
        case .work: .symbol("briefcase.fill")
        case .add: .symbol("plus")
        case .history: .symbol("clock.arrow.circlepath")
        case .place: .symbol("mappin.and.ellipse")
        case .charger: .symbol("bolt.fill")
        case .back: .symbol("chevron.left")
        case .disclosure: .symbol("chevron.right")
        case .vehicle: .symbol("car.fill")
        case .remove: .symbol("xmark")
        case .checkmark: .symbol("checkmark")
        case .avoidTolls: .symbol("creditcard")
        case .avoidHighways: .symbol("road.lanes")
        case .avoidFerries: .symbol("ferry")
        case .avoidBorders: .symbol("flag")
        case .categoryRestaurant: .symbol("fork.knife")
        case .categoryCafe: .symbol("cup.and.saucer")
        case .categoryMosque: .asset("icon-category-mosque", .template)
        case .categoryMarket: .symbol("cart")
        case .categoryPharmacy: .symbol("cross.case")
        case .categoryHotel: .symbol("bed.double")
        case .categoryATM: .symbol("banknote")
        case .menu: .symbol("line.3.horizontal")
        case .nearbyChargers: .symbol("bolt")
        case .recenter: .symbol("scope")
        case .settingsVehicle: .symbol("car")
        case .settingsCharging: .symbol("bolt")
        case .settingsRouting: .symbol("arrow.triangle.branch")
        case .settingsDisplay: .symbol("laptopcomputer.and.iphone")
        case .settingsAccount: .symbol("person.crop.circle")
        case .settingsPrivacy: .symbol("checkmark.shield")
        case .settingsSupport: .symbol("questionmark.circle")
        case .about: .symbol("info.circle")
        case .externalLink: .symbol("arrow.up.right.square")
        case .share: .symbol("square.and.arrow.up")
        case .copy: .symbol("doc.on.doc")
        case .time: .symbol("clock")
        case .address: .symbol("mappin")
        case .directions: .symbol("location.north.fill")
        case .warning: .symbol("exclamationmark.triangle")
        case .failure: .symbol("exclamationmark.triangle.fill")
        case .success: .symbol("checkmark.circle.fill")
        case .rating: .symbol("star.fill")
        case .favorite: .symbol("heart")
        case .favoriteSelected: .symbol("heart.fill")
        case .currentLocation: .symbol("scope")
        case .routeStop: .symbol("mappin")
        case .routeDestination: .symbol("flag.fill")
        case .reorder: .symbol("line.3.horizontal")
        case .reverseRoute: .symbol("arrow.up.arrow.down")
        case .planDriving: .symbol("car")
        case .planCharging: .symbol("battery.100.bolt")
        case .planDistance: .symbol("point.topleft.down.to.point.bottomright.curvepath")
        case .planChargeStops: .symbol("ev.charger")
        case .planEnergy: .symbol("bolt")
        case .planBattery: .symbol("battery.50")
        case .planEnergySaving: .symbol("leaf")
        case .planFaster: .symbol("hare")
        case .connectorType1: .symbol("ev.plug.ac.type.1")
        case .connectorType2: .symbol("ev.plug.ac.type.2")
        case .connectorCCS1: .symbol("ev.plug.dc.ccs1")
        case .connectorCCS2: .symbol("ev.plug.dc.ccs2")
        case .connectorCHAdeMO: .symbol("ev.plug.dc.chademo")
        case .connectorNACS: .symbol("ev.plug.dc.nacs")
        case .paymentContactless: .symbol("wave.3.right.circle")
        case .paymentCard: .symbol("creditcard")
        case .paymentApp: .symbol("iphone")
        case .paymentRFID: .symbol("person.text.rectangle")
        case .amenityRestroom: .symbol("toilet")
        case .amenityWifi: .symbol("wifi")
        case .amenityParking: .symbol("parkingsign")
        case .amenityPlayground: .symbol("figure.play")
        case .greenEnergy: .symbol("leaf")
        case .stopOptions: .rotatedSymbol("ellipsis", degrees: 90)
        case .replaceStop: .symbol("arrow.triangle.2.circlepath")
        case .avoidStation: .symbol("nosign")
        case .undo: .symbol("arrow.uturn.backward")
        case .detour: .symbol("arrow.turn.up.right")
        case .roadSide: .symbol("arrow.triangle.turn.up.right.diamond")
        case .planMap: .symbol("map")
        case .inspectStop: .symbol("plus.magnifyingglass")
        }
    }
}

extension AppIcon {
    /// Simgenin `Image` hali. Sistem menüsü (`Menu`) öğenin simgesini yalnızca `Image` olarak tanır; başka bir görünüm
    /// verilirse öğeyi barındırılmış görünüm olarak çizer ve öğenin VoiceOver etiketi kaybolur (iOS 27'de ölçüldü).
    /// Döndürülmüş semboller döndürülmeden verilir; menüde yalnızca düz simgeler kullanılır.
    public var image: Image {
        switch source {
        case .symbol(let name), .rotatedSymbol(let name, _):
            Image(systemName: name)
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
        case .rotatedSymbol(let name, let degrees):
            Image(systemName: name)
                .rotationEffect(.degrees(degrees))
                .accessibilityHidden(true)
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

#if DEBUG
#Preview("AppIcon") {
    let icons: [AppIcon] = [
        .search, .options, .savedPlans, .assistant, .settings, .dropdown,
        .close, .clearText, .home, .work, .add, .history, .place, .charger,
        .back, .disclosure, .vehicle, .remove, .checkmark,
        .avoidTolls, .avoidHighways, .avoidFerries, .avoidBorders,
        .categoryRestaurant, .categoryCafe, .categoryMosque, .categoryMarket,
        .categoryPharmacy, .categoryHotel, .categoryATM,
        .menu, .nearbyChargers, .recenter, .settingsVehicle, .settingsCharging, .settingsRouting, .settingsDisplay,
        .about, .externalLink, .share, .copy, .time, .address, .directions, .warning,
        .rating, .currentLocation, .routeStop, .routeDestination, .reorder, .reverseRoute, .planDriving, .planCharging,
        .planDistance, .planChargeStops, .planEnergy, .planEnergySaving, .planFaster, .connectorType1,
        .connectorType2, .connectorCCS1, .connectorCCS2, .connectorCHAdeMO,
        .connectorNACS, .paymentContactless, .paymentCard, .paymentApp, .paymentRFID, .amenityRestroom,
        .amenityWifi, .amenityParking, .amenityPlayground, .greenEnergy, .stopOptions, .replaceStop, .avoidStation,
        .undo, .detour, .roadSide,
    ]
    return HStack(spacing: Spacing.md) {
        ForEach(icons, id: \.self) { $0 }
    }
    .font(Typography.body)
    .foregroundStyle(Theme.textPrimary)
    .padding(Spacing.xl)
    .background(Theme.backgroundSheet)
}
#endif
