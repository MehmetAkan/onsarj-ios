/// Rota tercihleri okunamadı veya saklanamadı. Ekran ham ağ hatasını görmez (CLAUDE.md 6.3).
public enum RoutePreferencesError: Error, Sendable, Hashable {
    /// Bağlantı yok veya zaman aşımı.
    case offline
    /// Sunucu isteği reddetti ya da yanıt veremedi.
    case unavailable
}
