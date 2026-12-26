/// Bildirim izni.
///
/// Ekranlar bu protokolü bilir; somut uygulama (`SystemNotificationPermission`) yalnızca uygulama katmanında bağlanır
/// (CLAUDE.md 5.3 kural 2). İzin istemek APNs kaydı yapmaz: cihaz token'ı ve `PUT /me/push-device` ayrı iştir (K-09).
@MainActor
public protocol NotificationPermission: AnyObject {
    /// Şu anki izin durumu.
    func authorization() async -> NotificationAuthorization

    /// Uyarı ve ses iznini ister; sistem penceresi kapanınca yeni durumu döner. Durum `notDetermined` değilse sistem
    /// pencere açmaz, durum olduğu gibi döner.
    func requestAuthorization() async -> NotificationAuthorization
}
