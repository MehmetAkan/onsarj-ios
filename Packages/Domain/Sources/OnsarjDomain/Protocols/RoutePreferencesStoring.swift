/// Rota planlama tercihlerinin deposu. Ekranlar yalnızca bu protokolü bilir.
///
/// Durak stratejisi, kaçınmalar, ağlar ve kalıcı kaçınılan istasyonlar kullanıcının hesabındadır (backend).
public protocol RoutePreferencesStoring: Sendable {
    /// Güncel tercihler. Okunamazsa `RoutePreferencesError`.
    func load() async throws -> RoutePreferences

    /// Tercihleri saklar (önceki kaydın yerine geçer) ve saklanan halini döner. Saklanan hal gönderilenden farklı
    /// olabilir: tekrarlar atılır, iki listede birden bulunan ağ tercih edilende kalır. Saklanamazsa
    /// `RoutePreferencesError`; o zaman önceki kayıt geçerlidir.
    func save(_ preferences: RoutePreferences) async throws -> RoutePreferences
}
