import Testing
import UserNotifications

@testable import PushNotifications

@Suite("NotificationAuthorization")
struct NotificationAuthorizationTests {
    @Test(
        "Sistem durumu üç duruma indirilir",
        arguments: [
            (UNAuthorizationStatus.notDetermined, NotificationAuthorization.notDetermined),
            (.denied, .denied),
            (.authorized, .authorized),
            (.provisional, .authorized),
        ])
    func mapsSystemStatus(status: UNAuthorizationStatus, expected: NotificationAuthorization) {
        #expect(NotificationAuthorization(status) == expected)
    }
}
