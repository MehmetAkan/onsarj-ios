/// Yerel veritabanı hatası. Ayrıntı yalnızca günlük içindir; içerik (kayıt verisi) taşımaz.
public struct LocalDatabaseError: Error, Sendable, Equatable {
    /// Günlüğe yazılabilecek kısa açıklama (hatanın tipi; SQL ve değerler yok).
    public let summary: String

    init(_ error: any Error) {
        summary = String(describing: type(of: error))
    }
}
