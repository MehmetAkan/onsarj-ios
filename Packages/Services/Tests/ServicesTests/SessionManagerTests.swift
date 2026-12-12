import Foundation
import Networking
import OnsarjDomain
import Testing
import os

@testable import AuthService

@Suite("SessionManager")
struct SessionManagerTests {
    // MARK: - Açılış

    @Test("Saklı oturum yoksa misafir açılır ve saklanır; sonraki açılış aynı oturumu kullanır")
    func opensAndReusesGuest() async throws {
        let store = InMemorySessionStore()
        let first = try AuthHarness(store: store, route: AuthStub.guest(otherwise: AuthStub.error(404, "not_found")))
        await first.manager.start()
        #expect(await first.manager.state == .guest(UserAccount.ID("u-1")))
        #expect(store.load()?.tokens.refreshToken == "g-refresh")
        #expect(first.count("/auth/guest") == 1)

        let second = try AuthHarness(store: store) { _, _ in AuthStub.error(500, "internal") }
        await second.manager.start()
        #expect(await second.manager.state == .guest(UserAccount.ID("u-1")))
        #expect(await second.manager.accessToken() == "g-access")
        #expect(second.count("/auth/guest") == 0)
    }

    @Test("Açılıştan önce istenen token misafir oturumunu bekler; açılış bir kez çalışır")
    func accessTokenWaitsForStart() async throws {
        let harness = try AuthHarness(route: AuthStub.guest(otherwise: AuthStub.error(404, "not_found")))
        async let token = harness.manager.accessToken()
        async let started: Void = harness.manager.start()
        _ = await started
        #expect(await token == "g-access")
        #expect(harness.count("/auth/guest") == 1)
    }

    @Test("Misafir açılamazsa durum none kalır ve aynı açılışta yeniden denenmez")
    func guestFailureIsSingleAttempt() async throws {
        let harness = try AuthHarness { _, _ in AuthStub.error(429, "rate_limited") }
        await harness.manager.start()
        #expect(await harness.manager.state == .none)
        #expect(await harness.manager.accessToken() == nil)
        #expect(harness.count("/auth/guest") == 1)
        #expect(harness.store.load() == nil)
    }

    @Test("Saklı oturumun yenileme süresi geçmişse istek atılmadan biter, yeni misafir açılır")
    func expiredStoredSessionEnds() async throws {
        let store = InMemorySessionStore(AuthStub.stored("old", refreshExpiresAt: AuthStub.now.addingTimeInterval(-1)))
        let harness = try AuthHarness(
            store: store, route: AuthStub.guest(id: "u-2", otherwise: AuthStub.error(404, "not_found")))
        await harness.manager.start()
        #expect(harness.count("/auth/refresh") == 0)
        #expect(await harness.manager.state == .guest(UserAccount.ID("u-2")))
        #expect(await AuthStub.first(of: harness.manager.endings) == .registered)
    }

    // MARK: - Yenileme

    @Test("Eşzamanlı 401'ler tek yenilemeyi bekler; her istek bir kez tekrarlanır")
    func concurrentRefreshIsSingle() async throws {
        let refreshBody = OSAllocatedUnfairLock<String?>(initialState: nil)
        let harness = try AuthHarness(store: InMemorySessionStore(AuthStub.stored("old"))) { path, request in
            switch path {
            case "/auth/refresh":
                refreshBody.withLock { $0 = String(bytes: URLProtocolStub.body(of: request), encoding: .utf8) }
                return URLProtocolStub.Reply(200, json: #"{"tokens":\#(AuthStub.tokensJSON("new"))}"#)
            case "/me":
                return request.value(forHTTPHeaderField: "Authorization") == "Bearer new-access"
                    ? URLProtocolStub.Reply(204) : AuthStub.error(401, "invalid_token")
            default:
                return AuthStub.error(404, "not_found")
            }
        }
        await harness.manager.start()
        let request = APIRequest<EmptyResponse>(method: .get, path: "/me")
        try await withThrowingTaskGroup(of: EmptyResponse.self) { group in
            for _ in 0..<8 {
                group.addTask { try await harness.api.send(request) }
            }
            for try await response in group {
                #expect(response == EmptyResponse())
            }
        }
        #expect(harness.count("/auth/refresh") == 1)
        #expect(refreshBody.withLock { $0 } == #"{"refresh_token":"old-refresh"}"#)
        #expect(harness.store.load()?.tokens.refreshToken == "new-refresh")
        #expect(harness.store.load()?.userID == UserAccount.ID("u-0"))
        #expect(await harness.manager.state == .registered(UserAccount.ID("u-0")))
    }

    @Test("Yenileme reddedilirse Keychain temizlenir, sinyal gider ve yeni misafir açılır")
    func rejectedRefreshEndsSession() async throws {
        let harness = try AuthHarness(store: InMemorySessionStore(AuthStub.stored("old"))) { path, _ in
            switch path {
            case "/auth/refresh": AuthStub.error(401, "invalid_refresh_token")
            case "/auth/guest": URLProtocolStub.Reply(201, json: AuthStub.sessionJSON("g", id: "u-3"))
            default: AuthStub.error(401, "invalid_token")
            }
        }
        await harness.manager.start()
        let error = await #expect(throws: APIError.self) {
            try await harness.api.send(APIRequest<EmptyResponse>(method: .get, path: "/me"))
        }
        #expect(error?.requestID == "req-invalid_refresh_token")
        #expect(harness.count("/auth/refresh") == 1)
        #expect(await AuthStub.first(of: harness.manager.endings) == .registered)
        #expect(await harness.manager.state == .guest(UserAccount.ID("u-3")))
        #expect(harness.store.load()?.tokens.refreshToken == "g-refresh")
    }

    @Test("Yenileme süresi istemcide geçmişse refresh isteği atılmaz; oturum biter, yeni misafir açılır")
    func expiredRefreshIsNotSent() async throws {
        let clock = OSAllocatedUnfairLock(initialState: AuthStub.now)
        let harness = try AuthHarness(
            store: InMemorySessionStore(AuthStub.stored("old", refreshExpiresAt: AuthStub.now.addingTimeInterval(60))),
            now: { clock.withLock { $0 } },
            route: AuthStub.guest(id: "u-4", otherwise: AuthStub.error(401, "invalid_token")))
        await harness.manager.start()
        clock.withLock { $0 = AuthStub.now.addingTimeInterval(120) }
        let error = await #expect(throws: APIError.self) {
            try await harness.api.send(APIRequest<EmptyResponse>(method: .get, path: "/me"))
        }
        #expect(error?.requestID == "req-invalid_token")
        #expect(harness.count("/auth/refresh") == 0)
        #expect(await AuthStub.first(of: harness.manager.endings) == .registered)
        #expect(await harness.manager.state == .guest(UserAccount.ID("u-4")))
    }

    @Test("Bağlantı yokken yenileme oturumu bitirmez; asıl hata taşınır")
    func offlineRefreshKeepsSession() async throws {
        let harness = try AuthHarness(store: InMemorySessionStore(AuthStub.stored("old"))) { path, _ in
            path == "/auth/refresh" ? URLProtocolStub.Reply(503, json: "") : AuthStub.error(401, "invalid_token")
        }
        await harness.manager.start()
        await #expect(throws: APIError.undecodable(httpStatus: 503, requestID: nil)) {
            try await harness.api.send(APIRequest<EmptyResponse>(method: .get, path: "/me"))
        }
        #expect(harness.store.load()?.tokens.refreshToken == "old-refresh")
        #expect(await harness.manager.state == .registered(UserAccount.ID("u-0")))
    }

    // MARK: - Giriş ve çıkış

    @Test("Saklı oturum init'te okunur; ilk ekran ağ beklemeden seçilir")
    func restoredSessionIsReadAtInit() throws {
        let stored = AuthStub.stored("old", needsName: true)
        let harness = try AuthHarness(store: InMemorySessionStore(stored)) { _, _ in AuthStub.error(500, "internal") }
        #expect(harness.manager.restoredSession == stored)
    }

    @Test("Benimsenen oturum yeni çifti saklar; ad girilince ad adımı kalkar ve saklanır")
    func adoptAndCompleteName() async throws {
        let harness = try AuthHarness(route: AuthStub.guest(otherwise: AuthStub.error(404, "not_found")))
        await harness.manager.start()
        await harness.manager.adopt(AuthStub.stored("r", needsName: true))
        #expect(await harness.manager.accessToken() == "r-access")
        #expect(await harness.manager.needsName)
        #expect(harness.store.load()?.tokens.refreshToken == "r-refresh")

        await harness.manager.markNameCompleted()
        #expect(await !harness.manager.needsName)
        #expect(harness.store.load()?.needsName == false)
    }

    @Test("Çıkış oturumu temizler ve yeni misafir açar; oturum bitti sinyali verilmez")
    func signOutOpensGuestWithoutEnding() async throws {
        let harness = try AuthHarness(
            store: InMemorySessionStore(AuthStub.stored("old")),
            route: AuthStub.guest(id: "u-9", otherwise: AuthStub.error(404, "not_found")))
        await harness.manager.start()
        await harness.manager.signOut()
        #expect(await harness.manager.state == .guest(UserAccount.ID("u-9")))
        #expect(harness.store.load()?.kind == .guest)
        #expect(await AuthStub.first(of: harness.manager.endings) == nil)
    }
}
