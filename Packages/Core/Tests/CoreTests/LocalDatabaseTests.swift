import Foundation
import Storage
import Testing

/// Yerel veritabanının belge deposu; her test kendi bellekteki veritabanını kullanır.
@Suite("LocalDatabase")
struct LocalDatabaseTests {
    private let database: LocalDatabase

    init() throws {
        database = try LocalDatabase.inMemory()
    }

    private static func document(_ id: String, _ text: String, at seconds: TimeInterval) -> LocalDatabase.Document {
        LocalDatabase.Document(id: id, payload: Data(text.utf8), updatedAt: Date(timeIntervalSince1970: seconds))
    }

    @Test("Yazar, okur, aynı kimlikte yerine koyar ve siler")
    func roundTrip() async throws {
        #expect(try await database.document(kind: "a", id: "1") == nil)
        try await database.save(Self.document("1", "eski", at: 10), kind: "a")
        try await database.save(Self.document("1", "yeni", at: 20), kind: "a")
        #expect(try await database.document(kind: "a", id: "1") == Self.document("1", "yeni", at: 20))
        try await database.deleteDocument(kind: "a", id: "1")
        #expect(try await database.document(kind: "a", id: "1") == nil)
    }

    @Test("Türler birbirinden ayrıdır; liste en son yazılan başta")
    func kinds() async throws {
        try await database.save(Self.document("1", "x", at: 10), kind: "a")
        try await database.save(Self.document("2", "y", at: 30), kind: "a")
        try await database.save(Self.document("1", "z", at: 20), kind: "b")
        #expect(try await database.documents(kind: "a").map(\.id) == ["2", "1"])
        try await database.deleteDocuments(kind: "a")
        #expect(try await database.documents(kind: "a").isEmpty)
        #expect(try await database.documents(kind: "b").map(\.id) == ["1"])
    }
}
