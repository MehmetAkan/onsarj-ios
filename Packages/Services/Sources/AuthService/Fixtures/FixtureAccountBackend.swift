// Geçici (K-26): backend'in hesap uç noktalarını bellekte taklit eder; backend bağlanınca silinir.
#if DEBUG
import Foundation
import OnsarjDomain

/// Hesap uç noktalarının bellekteki taklidi (`Docs/Backend/account.md`).
///
/// İstek DTO'larını alır, backend'in yapacağı gibi doğrular (kurallar Domain'deki `UserAccount` sabitleridir),
/// bellekteki DTO'ya uygular ve güncel hesap DTO'sunu döner. Oturum kapatılınca veya hesap silinince sonraki her istek
/// `notSignedIn` ile reddedilir (gerçek backend `401` döner). Tek örneği `FixtureAccountRepository` aktörünün içinde
/// yaşar.
final class FixtureAccountBackend {
    private var account: AccountDTO
    private(set) var isSignedIn = true

    init(account: AccountDTO) {
        self.account = account
    }

    /// `GET /me`
    func getMe() throws -> AccountDTO {
        try requireSession()
        return account
    }

    /// `PATCH /me`
    func patchMe(_ request: UpdateAccountRequestDTO) throws -> AccountDTO {
        try requireSession()
        let name = request.fullName?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let name, !UserAccount.isValidName(name) { throw AccountRepositoryError.invalidName }
        var email: String??
        switch request.email {
        case .set(let address):
            let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
            guard UserAccount.isValidEmail(trimmed) else { throw AccountRepositoryError.invalidEmail }
            email = .some(trimmed)
        case .remove:
            email = .some(nil)
        case nil:
            email = nil
        }
        if let name { account.fullName = name }
        if let email { account.email = email }
        return account
    }

    /// `POST /auth/sign-out`
    func signOut() throws {
        try requireSession()
        isSignedIn = false
    }

    /// `DELETE /me`: hesap ve bağlı veriler silinir, oturum kapanır.
    func deleteMe() throws {
        try requireSession()
        isSignedIn = false
    }

    private func requireSession() throws {
        guard isSignedIn else { throw AccountRepositoryError.notSignedIn }
    }
}
#endif
