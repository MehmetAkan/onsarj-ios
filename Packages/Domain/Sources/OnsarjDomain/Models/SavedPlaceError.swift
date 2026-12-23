/// Kayıtlı yer işlemlerinin hataları.
public enum SavedPlaceError: Error, Sendable, Equatable {
    /// Kayıt sınırı doldu; yeni yer için bir kayıt silinmeli.
    case listFull
    /// Kayıt artık yok (başka cihazdan silinmiş olabilir).
    case notFound
    /// Ad boş ya da çok uzun.
    case invalidName
    /// İşlem kayıt gerektiriyor; istemcinin genel kayıt sinyali modalı açar (K-30).
    case registrationRequired
    /// Bağlantı yok ya da istek zaman aşımına uğradı.
    case offline
    /// Diğer hatalar; yeniden denenebilir.
    case unavailable
}
