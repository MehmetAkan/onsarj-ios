/// Açılış yapılandırmasının kaynağı (K-14). Açılışta backend'den alınır; alınamazsa cihazdaki son bilinen değer
/// kullanılır.
public protocol AppConfigProviding: Sendable {
    /// Bellekteki yapılandırma; hiç alınamadıysa ve cihazda yoksa `nil`.
    func currentConfig() async -> AppConfig?
    /// Backend'den yeniden alır; başarısızsa mevcut değer korunur.
    func refresh() async
}
