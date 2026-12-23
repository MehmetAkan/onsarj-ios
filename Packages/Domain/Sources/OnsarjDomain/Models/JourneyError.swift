/// Yolculuk işlemlerinin hataları.
public enum JourneyError: Error, Sendable, Equatable {
    /// Yolculuk ya da plan bulunamadı.
    case notFound
    /// Planın saklama süresi doldu; plan yeniden istenmeli.
    case planExpired
    /// Plan uygulanabilir değil (`plan_not_feasible`).
    case planNotFeasible
    /// Daha yeni bir yeniden plan başlatıldı; bu plan uygulanmamalı (`stale_plan`).
    case stalePlan
    /// Eylem bu durumda geçerli değil (`invalid_transition`).
    case invalidTransition
    /// Yolculuk başka bir işlemle değişti (`version_conflict`); güncel hali alınıp karar verilmeli.
    case versionConflict
    /// İşlem kayıt gerektiriyor; misafir yolculuk başlatamaz (K-30).
    case registrationRequired
    /// Bağlantı yok ya da istek zaman aşımına uğradı.
    case offline
    /// Diğer hatalar; yeniden denenebilir.
    case unavailable
}
