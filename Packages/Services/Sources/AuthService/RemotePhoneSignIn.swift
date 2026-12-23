import Networking
import OnsarjCore
import OnsarjDomain

/// Telefonla kayıt ve giriş (`POST /auth/otp/start`, `POST /auth/otp/verify`).
///
/// Doğrulama, misafir token'ını göndermesi için oturum yöneticisine bağlı istemciyle yapılır. Başarılı doğrulamada
/// yeni çift oturuma geçer (eski çift bırakılır) ve karşılama seçimi tamamlanmış sayılır (K-30).
public struct RemotePhoneSignIn: PhoneSignIn {
    private let client: APIClient
    private let session: SessionManager
    private let onboarding: OnboardingChoiceStore
    private let log = Log(.session)

    /// - Parameters:
    ///   - client: Token kaynağı `session` olan istemci.
    ///   - session: Doğrulanan oturumu benimseyen yönetici.
    ///   - onboarding: Kayıt olunca tamamlanan karşılama seçimi.
    public init(client: APIClient, session: SessionManager, onboarding: OnboardingChoiceStore) {
        self.client = client
        self.session = session
        self.onboarding = onboarding
    }

    public func start(phoneNumber: String) async throws(PhoneSignInError) -> OtpChallenge {
        do {
            let dto = try await client.send(AuthRequests.startOtp(phone: phoneNumber))
            return OtpChallenge(id: dto.challengeID, expiresIn: dto.expiresInS, resendAfter: dto.resendAfterS)
        } catch {
            throw Self.signInError(from: error, invalidInput: .invalidPhoneNumber)
        }
    }

    public func verify(_ challenge: OtpChallenge, code: String) async throws(PhoneSignInError) -> PhoneSignInResult {
        let dto: SessionDTO
        let signedIn: StoredSession
        do {
            dto = try await client.send(AuthRequests.verifyOtp(challengeID: challenge.id, code: code))
            signedIn = try SessionMapper.session(from: dto)
        } catch {
            throw Self.signInError(from: error, invalidInput: .invalidCode)
        }
        guard signedIn.kind == .registered else {
            log.error("Kod doğrulandı ama oturum kayıtlı değil.")
            throw .unavailable
        }
        await session.adopt(signedIn)
        onboarding.markCompleted()
        return PhoneSignInResult(isNewUser: dto.isNewUser, needsName: signedIn.needsName)
    }

    /// Ağ hatalarını ekranın hatasına çevirir. `invalidInput`: o uç noktada kullanıcının girdisinin reddi (`422`,
    /// `400 invalid_code`).
    static func signInError(from error: any Error, invalidInput: PhoneSignInError) -> PhoneSignInError {
        guard let apiError = error as? APIError else { return .unavailable }
        switch apiError {
        case .offline, .timedOut:
            return .offline
        case .server(let server):
            switch (server.httpStatus, server.code) {
            case (422, _), (400, .invalidCode): return invalidInput
            case (429, _): return .rateLimited(retryAfter: server.retryAfter.map { Int($0.components.seconds) })
            case (503, .smsUnavailable): return .smsUnavailable
            default: return .unavailable
            }
        default:
            return .unavailable
        }
    }
}
