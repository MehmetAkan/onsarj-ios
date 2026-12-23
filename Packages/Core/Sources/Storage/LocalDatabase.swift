import Foundation
import GRDB

/// Cihazdaki yerel veritabanı (K-06: SQLite, GRDB). Sunucu yanıtlarını bağlantı kesildiğinde kullanılmak üzere saklar
/// (CLAUDE.md 5.5); örneğin navigasyondaki etkin yolculuk ve gönderilmemiş son konum.
///
/// **Belge deposu:** Kayıtlar türüne (`kind`) ve kimliğine göre saklanan ham veridir (genellikle sunucu yanıtının
/// JSON'u). Veritabanı içeriği yorumlamaz; kodlama ve şema sürümü kaydı yazan servisindir. Böylece GRDB yalnızca bu
/// hedefte kalır, diğer modüller onun tiplerini görmez (Package.swift notu).
///
/// Dosya `Application Support/Onsarj/` altındadır, yedeğe girmez (yeniden indirilebilir önbellek) ve iOS'un varsayılan
/// dosya korumasıyla yazılır: cihaz ilk açıldıktan sonra ekran kilitliyken de okunur (navigasyon arka planda sürer).
/// Token ve kişisel veri buraya yazılmaz (CLAUDE.md 7).
public final class LocalDatabase: Sendable {
    /// Bir kayıt: veri ve son yazılma anı.
    public struct Document: Sendable, Equatable {
        public let id: String
        public let payload: Data
        public let updatedAt: Date

        public init(id: String, payload: Data, updatedAt: Date) {
            self.id = id
            self.payload = payload
            self.updatedAt = updatedAt
        }
    }

    private static let directoryName = "Onsarj"
    private static let fileName = "local.sqlite"

    private let queue: DatabaseQueue

    private init(queue: DatabaseQueue) throws(LocalDatabaseError) {
        self.queue = queue
        do {
            try Self.migrator.migrate(queue)
        } catch {
            throw LocalDatabaseError(error)
        }
    }

    /// Uygulamanın kalıcı veritabanı; klasör yoksa oluşturulur.
    public static func standard() throws(LocalDatabaseError) -> LocalDatabase {
        do {
            let support = try FileManager.default.url(
                for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            var directory = support.appending(path: directoryName, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try directory.setResourceValues(values)
            let queue = try DatabaseQueue(path: directory.appending(path: fileName).path(percentEncoded: false))
            return try LocalDatabase(queue: queue)
        } catch let error as LocalDatabaseError {
            throw error
        } catch {
            throw LocalDatabaseError(error)
        }
    }

    /// Bellekte, uygulama kapanınca silinen veritabanı; testler ve fixture kipi içindir.
    public static func inMemory() throws(LocalDatabaseError) -> LocalDatabase {
        do {
            return try LocalDatabase(queue: DatabaseQueue())
        } catch let error as LocalDatabaseError {
            throw error
        } catch {
            throw LocalDatabaseError(error)
        }
    }

    // MARK: - Belgeler

    /// `kind` türündeki `id` kaydı; yoksa `nil`.
    public func document(kind: String, id: String) async throws(LocalDatabaseError) -> Document? {
        try await read { db in
            let row = try Row.fetchOne(
                db, sql: "SELECT id, payload, updated_at FROM document WHERE kind = ? AND id = ?",
                arguments: [kind, id])
            return row.map(Self.document(from:))
        }
    }

    /// `kind` türündeki tüm kayıtlar, en son yazılan başta.
    public func documents(kind: String) async throws(LocalDatabaseError) -> [Document] {
        try await read { db in
            let rows = try Row.fetchAll(
                db, sql: "SELECT id, payload, updated_at FROM document WHERE kind = ? ORDER BY updated_at DESC",
                arguments: [kind])
            return rows.map(Self.document(from:))
        }
    }

    /// Kaydı yazar; aynı tür ve kimlikte kayıt varsa yerine geçer.
    public func save(_ document: Document, kind: String) async throws(LocalDatabaseError) {
        try await write { db in
            try db.execute(
                sql: """
                    INSERT INTO document (kind, id, payload, updated_at) VALUES (?, ?, ?, ?)
                    ON CONFLICT (kind, id) DO UPDATE SET payload = excluded.payload, updated_at = excluded.updated_at
                    """,
                arguments: [kind, document.id, document.payload, document.updatedAt.timeIntervalSince1970])
        }
    }

    /// Kaydı siler; yoksa bir şey yapmaz.
    public func deleteDocument(kind: String, id: String) async throws(LocalDatabaseError) {
        try await write { db in
            try db.execute(sql: "DELETE FROM document WHERE kind = ? AND id = ?", arguments: [kind, id])
        }
    }

    /// `kind` türündeki tüm kayıtları siler (ör. oturum kapanınca).
    public func deleteDocuments(kind: String) async throws(LocalDatabaseError) {
        try await write { db in
            try db.execute(sql: "DELETE FROM document WHERE kind = ?", arguments: [kind])
        }
    }

    // MARK: - Yardımcılar

    private static func document(from row: Row) -> Document {
        Document(
            id: row["id"], payload: row["payload"],
            updatedAt: Date(timeIntervalSince1970: row["updated_at"]))
    }

    private func read<T: Sendable>(
        _ body: @Sendable @escaping (Database) throws -> T
    ) async throws(LocalDatabaseError) -> T {
        do {
            return try await queue.read(body)
        } catch {
            throw LocalDatabaseError(error)
        }
    }

    private func write(_ body: @Sendable @escaping (Database) throws -> Void) async throws(LocalDatabaseError) {
        do {
            try await queue.write(body)
        } catch {
            throw LocalDatabaseError(error)
        }
    }

    /// Şema sürümleri. Yayımlanmış bir göç (migration) değiştirilmez; değişiklik yeni bir göçle eklenir.
    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1-documents") { db in
            try db.execute(
                sql: """
                    CREATE TABLE document (
                        kind TEXT NOT NULL,
                        id TEXT NOT NULL,
                        payload BLOB NOT NULL,
                        updated_at DOUBLE NOT NULL,
                        PRIMARY KEY (kind, id)
                    )
                    """)
        }
        return migrator
    }
}
