import OnsarjDomain

/// Araçtaki açılış listesinin içeriği: yarım kalan yolculuk (varsa en üstte), Son planlar ve Kayıtlı planlar.
/// Uygulama katmanı telefondaki listelerden kurar; liste cihazda tutulmaz.
public struct CarPlayLaunchEntries: Equatable, Sendable {
    public let resume: CarPlayResumeEntry?
    public let recent: [CarPlayPlanEntry]
    public let saved: [CarPlayPlanEntry]
    /// Listelerden biri alınamadı (ör. bağlantı yok); boş liste "plan yok" değil "alınamadı" demektir.
    public let isIncomplete: Bool

    public init(
        resume: CarPlayResumeEntry?, recent: [CarPlayPlanEntry], saved: [CarPlayPlanEntry], isIncomplete: Bool
    ) {
        self.resume = resume
        self.recent = recent
        self.saved = saved
        self.isIncomplete = isIncomplete
    }

    /// Gösterilecek satır yok.
    public var isEmpty: Bool {
        resume == nil && recent.isEmpty && saved.isEmpty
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

/// Son ya da kayıtlı bir plan. Seçilince plan telefondaki gibi güncel araç, batarya ve tercihlerle yeniden hesaplanır;
/// listedeki eski özet (varış, batarya) kullanılmaz.
public struct CarPlayPlanEntry: Equatable, Sendable, Identifiable {
    public let id: String
    /// Satırın başlığı: kayıtlı planda kaydın adı, son planda hedefin adı.
    public let title: String
    /// Satırın alt metni: kayıtlı planda hedef, son planda başlangıç.
    public let detail: String?
    /// Planın noktaları (telefonda Hedefler bununla açılır).
    public let draft: RouteDraft
    /// Plan kayıtlı girdiden hesaplanacaksa kaydın kimliği (telefondaki `SavedPlanLaunch` ile aynı kural).
    public let savedPlanID: SavedPlan.ID?

    public init(id: String, title: String, detail: String?, draft: RouteDraft, savedPlanID: SavedPlan.ID?) {
        self.id = id
        self.title = title
        self.detail = detail
        self.draft = draft
        self.savedPlanID = savedPlanID
    }
}

/// Araçtan plan başlatılamayan durum; liste yerine kısa bir açıklama gösterilir. Apple'ın kuralı gereği metin
/// sürücüyü telefona yönlendirmez.
public enum CarPlayLaunchBlocker: Equatable, Sendable {
    /// Misafir ya da oturum yok (K-30: plan yalnızca kayıtlı kullanıcıya açık).
    case signInRequired
    /// Konum izni verilmemiş; navigasyon konumsuz çalışmaz.
    case locationRequired
}
