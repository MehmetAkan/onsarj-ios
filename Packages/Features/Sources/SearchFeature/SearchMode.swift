import OnsarjDomain

/// Arama sayfasının kipi.
public enum SearchMode: Sendable, Hashable {
    /// Ana sayfadan açılan arama: kayıtlı yerler, geçmiş ve öneriler.
    case browse
    /// Bir rota noktası seçmek için açılan arama (ör. "Durak ekle"). Üstte başlık görünür; seçilen satır
    /// `onSelect` ile bildirilir. `offersCurrentLocation` ise başlangıç halinde ilk satır "Benim konumum"dur.
    case pick(title: SearchPickTitle, offersCurrentLocation: Bool)
    /// Kaydedilecek yeri seçmek için açılan arama ("Kaydedilenler"de "Ev ekle", "Yer ekle"). Üstte başlık görünür;
    /// seçilen satır bu türde kaydedilir ve kayıt `onPlaceSaved` ile bildirilir. Kayıtlı yer çipleri gösterilmez.
    case save(SavedPlace.Kind)
}

/// Seçim kipinin başlığı.
public enum SearchPickTitle: Sendable, Hashable {
    /// "Durak ekle": seçilen yer hedeften önceye eklenir.
    case addStop
    /// "Başlangıç seç".
    case chooseStart
    /// "Durak seç": bir ara durağın yerine geçecek yer.
    case chooseStop
    /// "Hedef seç".
    case chooseDestination
}
