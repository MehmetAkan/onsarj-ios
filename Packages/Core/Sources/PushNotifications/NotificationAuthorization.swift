import UserNotifications

/// Uygulamanın bildirim izni durumu.
///
/// Sistemin durumları, ekranların ayırt etmesi gereken üç duruma indirilir (`LocationAuthorization` gibi). Sessiz
/// teslim (`provisional`) ve App Clip'lerin geçici izni (`ephemeral`) bildirim gösterilebildiği için `authorized`
/// sayılır.
public enum NotificationAuthorization: Sendable, Equatable {
    /// Henüz sorulmadı. İzin istenebilir.
    case notDetermined
    /// Kullanıcı reddetti. Yeniden sorulamaz; yalnızca Ayarlar'dan açılabilir.
    case denied
    /// Bildirim gösterilebilir.
    case authorized

    init(_ status: UNAuthorizationStatus) {
        switch status {
        case .notDetermined:
            self = .notDetermined
        case .denied:
            self = .denied
        case .authorized, .provisional:
            self = .authorized
        #if os(iOS)
        case .ephemeral:
            self = .authorized
        #endif
        @unknown default:
            self = .denied
        }
    }
}
