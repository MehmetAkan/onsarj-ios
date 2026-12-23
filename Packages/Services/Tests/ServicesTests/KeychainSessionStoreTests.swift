import Foundation
import OnsarjDomain
import Testing

@testable import AuthService

/// Gerçek Keychain'e yazar; kendi servis adını kullanır ve sonunda siler.
@Suite("KeychainSessionStore")
struct KeychainSessionStoreTests {
    @Test("Oturumu yazar, okur ve temizler")
    func roundTrip() throws {
        let store = KeychainSessionStore(service: "com.onsarj.tests.session.\(UUID().uuidString)")
        defer { try? store.clear() }
        let session = StoredSession(
            userID: UserAccount.ID("u-1"), kind: .registered,
            tokens: SessionTokens(
                accessToken: "a", accessExpiresAt: Date(timeIntervalSince1970: 1_797_071_400), refreshToken: "r",
                refreshExpiresAt: Date(timeIntervalSince1970: 1_799_749_800)),
            needsName: true)
        #expect(store.load() == nil)
        try store.save(session)
        #expect(store.load() == session)
        let rotated = SessionTokens(
            accessToken: "a2", accessExpiresAt: .distantFuture, refreshToken: "r2", refreshExpiresAt: .distantFuture)
        try store.save(session.replacing(tokens: rotated))
        #expect(store.load()?.tokens.refreshToken == "r2")
        #expect(store.load()?.needsName == true, "Yenileme ad adımını korumalı")
        try store.save(session.withNameCompleted())
        #expect(store.load()?.needsName == false)
        try store.clear()
        #expect(store.load() == nil)
    }
}
