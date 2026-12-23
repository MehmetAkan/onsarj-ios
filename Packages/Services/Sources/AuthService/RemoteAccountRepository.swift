import Networking
import OnsarjDomain

/// Kayıtlı kullanıcının hesabı (`GET`/`PATCH`/`DELETE /me`, `POST /auth/logout`).
///
/// Sözleşmede e-posta ve kısa destek kimliği yoktur: `supportsEmail` `false`, `supportID` `nil`
/// (`Docs/Backend/api-inceleme.md` 2.1). Çıkışta ve silmede oturum kapanır, yeni misafir açılır ve karşılama seçimi
/// sıfırlanır (K-30).
public struct RemoteAccountRepository: AccountRepository {
    public let supportsEmail = false

    private let client: APIClient
    private let session: SessionManager
    private let onboarding: OnboardingChoiceStore

    /// - Parameters:
    ///   - client: Token kaynağı `session` olan istemci.
    ///   - session: Çıkışta kapanan oturum.
    ///   - onboarding: Çıkışta sıfırlanan karşılama seçimi.
    public init(client: APIClient, session: SessionManager, onboarding: OnboardingChoiceStore) {
        self.client = client
        self.session = session
        self.onboarding = onboarding
    }

    public func account() async throws -> UserAccount {
        try await requireRegistered()
        return try await SessionMapper.account(from: client.send(AuthRequests.me))
    }

    /// `PATCH /me {given_name, family_name}`; sunucu `full_name`'i bunlardan üretir.
    public func updateName(_ name: PersonName) async throws -> UserAccount {
        guard let name = name.normalized else { throw AccountRepositoryError.invalidName }
        do {
            let request = try AuthRequests.updateName(given: name.first, family: name.last)
            let account = try await SessionMapper.account(from: client.send(request))
            await session.markNameCompleted()
            return account
        } catch APIError.server(let error) where error.code == .registrationRequired {
            throw AccountRepositoryError.registrationRequired
        } catch APIError.server(let error) where error.httpStatus == 422 {
            throw AccountRepositoryError.invalidName
        }
    }

    public func updateEmail(_ email: String?) async throws -> UserAccount {
        throw AccountRepositoryError.emailUnsupported
    }

    /// Sunucu oturumu zaten tanımıyorsa (`401`) çıkış yine yerelde tamamlanır.
    public func signOut() async throws {
        do {
            _ = try await client.send(AuthRequests.logout)
        } catch APIError.server(let error) where error.httpStatus == 401 {
            // Oturum sunucuda zaten geçersiz; yerel çıkış yeterli.
        }
        await endLocally()
    }

    public func deleteAccount() async throws {
        _ = try await client.send(AuthRequests.deleteMe)
        await endLocally()
    }

    private func requireRegistered() async throws {
        guard case .registered = await session.state else { throw AccountRepositoryError.notSignedIn }
    }

    private func endLocally() async {
        onboarding.reset()
        await session.signOut()
    }
}
