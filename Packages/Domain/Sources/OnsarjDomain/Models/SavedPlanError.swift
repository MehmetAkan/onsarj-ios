/// Kayıtlı plan işlemlerinin hataları.
public enum SavedPlanError: Error, Sendable, Equatable {
    /// Kayıt sınırı doldu; yeni plan için bir kayıt silinmeli.
    case listFull
    /// Kaydedilecek planın saklama süresi doldu ya da plan yok; plan yeniden istenmeli.
    case planExpired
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
