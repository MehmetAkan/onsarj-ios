import Foundation
import OnsarjDomain
import Testing

@testable import AuthService

@Suite("Hesap: eşleme ve istek DTO'ları")
struct AccountMapperTests {
    private static let valid = AccountDTO(
        id: "usr_1",
        supportId: "3052735",
        fullName: "Ayşe Kaya",
        phoneNumber: "+905321234567",
        email: "",
        createdAt: "2026-09-14T08:30:00Z"
    )

    @Test("Geçerli kayıt eşlenir; boş e-posta yok sayılır")
    func mapsValidRecord() throws {
        let account = try AccountMapper.account(from: Self.valid)
        #expect(account.id == UserAccount.ID("usr_1"))
        #expect(account.supportID == "3052735")
        #expect(account.phoneNumber == "+905321234567")
        #expect(account.email == nil)
        #expect(account.createdAt == Date(timeIntervalSince1970: 1_789_374_600))
    }

    /// Bozulan alan: anahtar yolu, yeni değer ve beklenen hatalı alan.
    struct BrokenField: Sendable, CustomTestStringConvertible {
        let keyPath: WritableKeyPath<AccountDTO, String?> & Sendable
        let value: String?
        let field: AccountDTO.CodingKeys

        var testDescription: String { field.rawValue }
    }

    @Test(
        "Eksik veya geçersiz zorunlu alan hata verir",
        arguments: [
            BrokenField(keyPath: \.id, value: nil, field: .id),
            BrokenField(keyPath: \.supportId, value: "30-52", field: .supportId),
            BrokenField(keyPath: \.fullName, value: "", field: .fullName),
            BrokenField(keyPath: \.phoneNumber, value: "05321234567", field: .phoneNumber),
            BrokenField(keyPath: \.createdAt, value: "dün", field: .createdAt),
        ]
    )
    func rejectsInvalidField(_ broken: BrokenField) {
        var dto = Self.valid
        dto[keyPath: broken.keyPath] = broken.value
        #expect(throws: AccountMappingError(field: broken.field)) { try AccountMapper.account(from: dto) }
    }

    @Test("PATCH /me: yalnızca gönderilen alan; e-posta kaldırma null yazılır")
    func requestEncoding() throws {
        #expect(try json(UpdateAccountRequestDTO(fullName: "Ayşe")) == #"{"fullName":"Ayşe"}"#)
        #expect(try json(UpdateAccountRequestDTO(email: "a@b.co")) == #"{"email":"a@b.co"}"#)
        #expect(try json(UpdateAccountRequestDTO(email: nil)) == #"{"email":null}"#)
    }

    private func json(_ value: some Encodable) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try #require(String(bytes: try encoder.encode(value), encoding: .utf8))
    }
}

@Suite("Hesap: fixture yazmaları")
struct FixtureAccountWriteTests {
    @Test("Fixture hesabı okunur")
    func readsFixture() async throws {
        let account = try await FixtureAccountRepository().account()
        #expect(account.supportID == "3052735")
        #expect(account.email == nil)
    }

    @Test("Ad kırpılarak kaydedilir; geçersiz ad reddedilir ve değişmez")
    func updateName() async throws {
        let repository = FixtureAccountRepository()
        #expect(try await repository.updateName("  Ayşe Kaya ").fullName == "Ayşe Kaya")
        await #expect(throws: AccountRepositoryError.invalidName) { try await repository.updateName(" A ") }
        #expect(try await repository.account().fullName == "Ayşe Kaya")
    }

    @Test("E-posta eklenir, geçersizi reddedilir, nil kaldırır")
    func updateEmail() async throws {
        let repository = FixtureAccountRepository()
        #expect(try await repository.updateEmail(" ayse@example.com ").email == "ayse@example.com")
        await #expect(throws: AccountRepositoryError.invalidEmail) { try await repository.updateEmail("ayse@") }
        #expect(try await repository.account().email == "ayse@example.com")
        #expect(try await repository.updateEmail(nil).email == nil)
    }

    @Test("Çıkış ve hesap silme oturumu kapatır; sonraki istekler reddedilir")
    func signOutAndDelete() async throws {
        let signedOut = FixtureAccountRepository()
        try await signedOut.signOut()
        await #expect(throws: AccountRepositoryError.notSignedIn) { try await signedOut.account() }

        let deleted = FixtureAccountRepository()
        try await deleted.deleteAccount()
        await #expect(throws: AccountRepositoryError.notSignedIn) { try await deleted.updateName("Ayşe") }
        await #expect(throws: AccountRepositoryError.notSignedIn) { try await deleted.deleteAccount() }
    }
}
