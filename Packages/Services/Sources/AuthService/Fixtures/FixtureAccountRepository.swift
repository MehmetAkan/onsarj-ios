// Geçici veri (K-23, K-26): backend hazır olana kadar hesap bu dosyadan gelir; backend bağlanınca dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain

/// Hesabı gömülü JSON'dan veren ve yazma isteklerini bellekte bir backend gibi işleyen depo.
///
/// - **Okuma:** `JSONDecoder` → `AccountDTO` → `AccountMapper`; gerçek yanıtla aynı yol.
/// - **Yazma (K-26):** Domain isteği backend istek DTO'suna (`UpdateAccountRequestDTO`) çevrilir;
///   `FixtureAccountBackend` isteği doğrular, uygular ve yanıt DTO'sunu döner; yanıt yine eşlemeden geçer.
/// - Değişiklikler yalnızca bellektedir: uygulama yeniden açılınca hesap ve oturum fixture'a döner.
public actor FixtureAccountRepository: AccountRepository {
    private var backend: FixtureAccountBackend?

    public init() {}

    public func account() async throws -> UserAccount {
        try AccountMapper.account(from: try loadedBackend().getMe())
    }

    public func updateName(_ fullName: String) async throws -> UserAccount {
        try AccountMapper.account(from: try loadedBackend().patchMe(UpdateAccountRequestDTO(fullName: fullName)))
    }

    public func updateEmail(_ email: String?) async throws -> UserAccount {
        try AccountMapper.account(from: try loadedBackend().patchMe(UpdateAccountRequestDTO(email: email)))
    }

    public func signOut() async throws {
        try loadedBackend().signOut()
    }

    public func deleteAccount() async throws {
        try loadedBackend().deleteMe()
    }

    /// Bellekteki backend; ilk çağrıda JSON'dan kurulur.
    private func loadedBackend() throws -> FixtureAccountBackend {
        if let backend { return backend }
        let dto = try JSONDecoder().decode(AccountDTO.self, from: Data(fixtureAccountJSON.utf8))
        let created = FixtureAccountBackend(account: dto)
        backend = created
        return created
    }
}
#endif
