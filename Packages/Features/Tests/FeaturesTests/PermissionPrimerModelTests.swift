import CoreLocation
import LocationKit
import PushNotifications
import Testing

@testable import HomeMapFeature

@MainActor
@Suite("PermissionPrimerModel")
struct PermissionPrimerModelTests {
    @Test("Yalnızca sorulmamış izinler, önce konum olmak üzere listelenir")
    func pendingItemsKeepOrder() async {
        let both = await PermissionPrimerItem.pending(
            locationSource: PrimerLocationSource(.notDetermined),
            notificationPermission: PrimerNotificationPermission(.notDetermined))
        let notificationsOnly = await PermissionPrimerItem.pending(
            locationSource: PrimerLocationSource(.authorized),
            notificationPermission: PrimerNotificationPermission(.notDetermined))
        let none = await PermissionPrimerItem.pending(
            locationSource: PrimerLocationSource(.denied),
            notificationPermission: PrimerNotificationPermission(.denied))

        #expect(both == [.location, .notifications])
        #expect(notificationsOnly == [.notifications])
        #expect(none.isEmpty)
    }

    @Test("Her sayfanın Devam'ı yalnızca o sayfanın iznini ister; son sayfada ekran biter")
    func asksOnePermissionPerPage() async {
        let journal = RequestJournal()
        let location = PrimerLocationSource(.notDetermined, journal: journal)
        let notifications = PrimerNotificationPermission(.notDetermined, journal: journal)
        let model = PermissionPrimerModel(
            items: [.location, .notifications], locationSource: location, notificationPermission: notifications)
        #expect(model.current == .location)

        let finishedAfterLocation = await model.continueTapped()

        #expect(!finishedAfterLocation)
        #expect(journal.requests == ["location"])
        #expect(model.current == .notifications)
        #expect(model.index == 1)

        let finishedAfterNotifications = await model.continueTapped()

        #expect(finishedAfterNotifications)
        #expect(journal.requests == ["location", "notifications"])
        #expect(!model.isRequesting)
    }

    @Test("Listede olmayan izin istenmez")
    func requestsOnlyListedItems() async {
        let journal = RequestJournal()
        let model = PermissionPrimerModel(
            items: [.notifications],
            locationSource: PrimerLocationSource(.denied, journal: journal),
            notificationPermission: PrimerNotificationPermission(.notDetermined, journal: journal))

        let finished = await model.continueTapped()

        #expect(finished)
        #expect(journal.requests == ["notifications"])
    }

    @Test("Sorulacak izin yoksa Devam hiçbir pencere açmadan biter")
    func finishesWithoutItems() async {
        let journal = RequestJournal()
        let model = PermissionPrimerModel(
            items: [],
            locationSource: PrimerLocationSource(.notDetermined, journal: journal),
            notificationPermission: PrimerNotificationPermission(.notDetermined, journal: journal))

        #expect(model.current == nil)
        #expect(await model.continueTapped())
        #expect(journal.requests.isEmpty)
    }
}

/// İsteklerin sırası.
@MainActor
private final class RequestJournal {
    var requests: [String] = []
}

/// Konum kaynağı: izin istenince sistem penceresi kapanmış gibi kullanıcı "izin ver" der.
@MainActor
private final class PrimerLocationSource: LocationSource {
    private(set) var authorization: LocationAuthorization
    private let journal: RequestJournal?
    private var continuations: [AsyncStream<LocationAuthorization>.Continuation] = []

    init(_ authorization: LocationAuthorization, journal: RequestJournal? = nil) {
        self.authorization = authorization
        self.journal = journal
    }

    func requestAuthorization() {
        journal?.requests.append("location")
        guard authorization == .notDetermined else { return }
        authorization = .authorized
        Task { @MainActor in
            for continuation in continuations { continuation.yield(.authorized) }
        }
    }

    func authorizationUpdates() -> AsyncStream<LocationAuthorization> {
        let (stream, continuation) = AsyncStream.makeStream(of: LocationAuthorization.self)
        continuations.append(continuation)
        continuation.yield(authorization)
        return stream
    }

    func locationUpdates() -> AsyncStream<CLLocation> {
        AsyncStream { _ in }
    }
}

/// Bildirim izni: istenince kullanıcı "izin verme" der.
@MainActor
private final class PrimerNotificationPermission: NotificationPermission {
    private var status: NotificationAuthorization
    private let journal: RequestJournal?

    init(_ status: NotificationAuthorization, journal: RequestJournal? = nil) {
        self.status = status
        self.journal = journal
    }

    func authorization() async -> NotificationAuthorization { status }

    func requestAuthorization() async -> NotificationAuthorization {
        journal?.requests.append("notifications")
        if status == .notDetermined { status = .denied }
        return status
    }
}
