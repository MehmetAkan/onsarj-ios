import OnsarjCore
import UserNotifications

/// Bildirim iznini `UNUserNotificationCenter` üzerinden veren `NotificationPermission`.
@MainActor
public final class SystemNotificationPermission: NotificationPermission {
    private let log = Log(.permissions)

    public init() {}

    public func authorization() async -> NotificationAuthorization {
        await NotificationAuthorization(Self.status())
    }

    public func requestAuthorization() async -> NotificationAuthorization {
        do {
            _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            log.notice("Bildirim izni istenemedi: \(error)")
        }
        return await authorization()
    }

    /// Sistemdeki izin durumu. Ayarlar nesnesi aktörler arasında taşınamadığı için yalnızca durum alınır.
    private nonisolated static func status() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }
}
