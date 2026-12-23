import Foundation
import Storage
import Testing

/// Gerçek Keychain'e yazar; her test kendi servis adını kullanır ve sonunda siler.
@Suite("KeychainStore")
struct KeychainStoreTests {
    private let store = KeychainStore(service: "com.onsarj.tests.\(UUID().uuidString)")

    @Test("Yazar, okur, günceller ve siler")
    func roundTrip() throws {
        defer { try? store.remove("a") }
        #expect(try store.data(for: "a") == nil)
        try store.set(Data("1".utf8), for: "a")
        #expect(try store.data(for: "a") == Data("1".utf8))
        try store.set(Data("2".utf8), for: "a")
        #expect(try store.data(for: "a") == Data("2".utf8))
        try store.remove("a")
        #expect(try store.data(for: "a") == nil)
        try store.remove("a")
    }
}
