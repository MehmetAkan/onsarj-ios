import OnsarjDomain

/// Araçtaki açılış listesinin içeriği, sürücü için sırasıyla: yarım kalan yolculuk, Ev ve İş, Son planlar, Kayıtlı
/// planlar ve en altta diğer kayıtlı yerleri açan tek satır. Liste kısa tutulur: Son planlardan `recentLimit`, Kayıtlı
/// planlardan `savedLimit` satır gösterilir; diğer yerler ayrı listededir. Uygulama katmanı telefondaki listelerden
/// kurar; liste cihazda tutulmaz.
public struct CarPlayLaunchEntries: Equatable, Sendable {
    public static let recentLimit = 3
    public static let savedLimit = 5

    public let resume: CarPlayResumeEntry?
    /// Ev ve İş; kayıtlı olmayan çıkmaz.
    public let shortcuts: [CarPlayPlanEntry]
    public let recent: [CarPlayPlanEntry]
    public let saved: [CarPlayPlanEntry]
    /// Ev ve İş dışındaki kayıtlı yerler; açılış listesinde tek satır, seçilince kendi listesi.
    public let places: [CarPlayPlanEntry]
    /// Listelerden biri alınamadı (ör. bağlantı yok); boş liste "plan yok" değil "alınamadı" demektir.
    public let isIncomplete: Bool

    public init(
        resume: CarPlayResumeEntry?,
        shortcuts: [CarPlayPlanEntry] = [],
        recent: [CarPlayPlanEntry],
        saved: [CarPlayPlanEntry],
        places: [CarPlayPlanEntry] = [],
        isIncomplete: Bool
    ) {
        self.resume = resume
        self.shortcuts = shortcuts
        self.recent = Array(recent.prefix(Self.recentLimit))
        self.saved = Array(saved.prefix(Self.savedLimit))
        self.places = places
        self.isIncomplete = isIncomplete
    }

    /// Gösterilecek satır yok.
    public var isEmpty: Bool {
        resume == nil && shortcuts.isEmpty && recent.isEmpty && saved.isEmpty && places.isEmpty
    }
}

/// Yarım kalan yolculuk; seçilince navigasyon sıradaki duraktan sürer (telefondaki "Devam et").
public struct CarPlayResumeEntry: Equatable, Sendable {
    /// Hedefin adı; bilinmiyorsa `nil`.
    public let destinationName: String?

    public init(destinationName: String?) {
        self.destinationName = destinationName
    }
}

/// Son ya da kayıtlı bir plan veya kayıtlı bir yer (Ev, İş, diğerleri; konumdan o yere). Seçilince plan telefondaki
/// gibi güncel araç, batarya ve tercihlerle hesaplanır; listedeki eski özet (varış, batarya) kullanılmaz.
public struct CarPlayPlanEntry: Equatable, Sendable, Identifiable {
    public let id: String
    /// Satırın başlığı: kayıtlı planda kaydın adı, son planda hedefin adı, yerde "Ev", "İş" ya da kaydın adı.
    public let title: String
    /// Satırın alt metni: kayıtlı planda hedef, son planda başlangıç, yerde adres.
    public let detail: String?
    /// Planın noktaları (telefonda Hedefler bununla açılır).
    public let draft: RouteDraft
    /// Plan kayıtlı girdiden hesaplanacaksa kaydın kimliği (telefondaki `SavedPlanLaunch` ile aynı kural).
    public let savedPlanID: SavedPlan.ID?
    /// Satır Ev ya da İş ise türü (simgesi buna göre); diğer satırlarda `nil`.
    public let shortcut: CarPlayShortcutPlace?

    public init(
        id: String,
        title: String,
        detail: String?,
        draft: RouteDraft,
        savedPlanID: SavedPlan.ID?,
        shortcut: CarPlayShortcutPlace? = nil
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.draft = draft
        self.savedPlanID = savedPlanID
        self.shortcut = shortcut
    }
}

/// Açılış listesinin ve gösterge paneli düğmelerinin kısayolları: Ev ve İş.
public enum CarPlayShortcutPlace: Equatable, Sendable {
    case home
    case work
}

/// Araçtan plan başlatılamayan durum; liste yerine kısa bir açıklama gösterilir. Apple'ın kuralı gereği metin
/// sürücüyü telefona yönlendirmez.
public enum CarPlayLaunchBlocker: Equatable, Sendable {
    /// Misafir ya da oturum yok (K-30: plan yalnızca kayıtlı kullanıcıya açık).
    case signInRequired
    /// Konum izni verilmemiş; navigasyon konumsuz çalışmaz.
    case locationRequired
}
