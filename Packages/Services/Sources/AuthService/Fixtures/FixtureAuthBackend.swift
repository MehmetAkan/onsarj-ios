#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import os

/// Kimlik ve hesap uç noktalarının Debug fixture'ı (K-23, K-26): bellekte bir backend gibi davranır. Yanıtlar
/// sözleşmedeki şemalardır (`Session`, `OtpChallenge`, `User`, `Error`), istekler sözleşmedeki kurallarla doğrulanır.
///
/// - Kod her zaman `validCode`'dur; başkası `400 invalid_code`.
/// - Numara E.164 değilse `422 validation_failed`.
/// - Senaryo (`-onsarjAuthScenario`): `newUser` (varsayılan; numara yeni, ad adımı gelir), `existingUser` (numara
///   kayıtlı ve adlı; ad adımı gelmez), `registered` (uygulama kayıtlı ve adlı bir oturumla açılır).
/// - Rızalar (`GET`/`PUT /me/consents`): yeni kullanıcı ve misafirin kaydı yoktur. Kayıtlı hesaplar şartları ve
///   aydınlatmayı `consentVersion` sürümünde kabul etmiştir; `-onsarjConsentScenario outdated` ile eski sürümde.
public final class FixtureAuthBackend: Sendable {
    /// Senaryo; başlatma argümanından okunur.
    public enum Scenario: String, Sendable {
        case newUser
        case existingUser
        case registered

        /// `-onsarjAuthScenario` argümanının `UserDefaults` anahtarı.
        public static let userDefaultsKey = "onsarjAuthScenario"

        /// Tanınmayan ya da eksik değer varsayılan senaryodur.
        public init(value: String?) {
            self = value.flatMap(Scenario.init(rawValue:)) ?? .newUser
        }
    }

    /// Kayıtlı hesapların rıza senaryosu; başlatma argümanından okunur.
    public enum ConsentScenario: String, Sendable {
        /// Şartlar ve aydınlatma güncel sürümde kabul edilmiş.
        case current
        /// Eski sürüm kabul edilmiş; açılışta "Şartlar güncellendi" onayı gelir.
        case outdated

        /// `-onsarjConsentScenario` argümanının `UserDefaults` anahtarı.
        public static let userDefaultsKey = "onsarjConsentScenario"

        /// Tanınmayan ya da eksik değer `current`'tır.
        public init(value: String?) {
            self = value.flatMap(ConsentScenario.init(rawValue:)) ?? .current
        }
    }

    /// Fixture app-config'teki (`FixtureAppConfigBackend`) yasal belgelerin güncel sürümü.
    static let consentVersion = "2026-11"

    /// Fixture'ın kabul ettiği tek kod.
    public static let validCode = "123456"
    /// Kayıtlı hesabın numarası ve adı (`existingUser`, `registered`).
    public static let registeredPhone = "+905321234567"
    public static let registeredName = "Mehmet Yılmaz"

    struct User {
        let id: String
        var kind: StoredSession.Kind
        var phone: String?
        var fullName: String?
        var givenName: String?
        var familyName: String?
        /// Profil fotoğrafının adresi (`+Profile`).
        var avatarURL: URL?
        let createdAt: Date
        /// tür (`ConsentKind.rawValue`) → kayıt; tür başına tek kayıt.
        var consents: [String: ConsentRecord] = [:]
    }

    struct ConsentRecord {
        let version: String
        let accepted: Bool
        let recordedAt: Date
    }

    struct State {
        var users: [String: User] = [:]
        /// access token → kullanıcı kimliği.
        var accessTokens: [String: String] = [:]
        /// refresh token → kullanıcı kimliği.
        var refreshTokens: [String: String] = [:]
        /// challenge_id → numara.
        var challenges: [String: String] = [:]
    }

    private let scenario: Scenario
    private let consentScenario: ConsentScenario
    let state = OSAllocatedUnfairLock(initialState: State())
    /// `registered` senaryosunda açılıştaki saklı oturum.
    public let initialSession: StoredSession?

    public init(scenario: Scenario, consents: ConsentScenario = .current) {
        self.scenario = scenario
        consentScenario = consents
        guard scenario == .registered else {
            initialSession = nil
            return
        }
        let user = Self.registeredUser(phone: Self.registeredPhone, consents: consents)
        let tokens = Self.newTokens()
        state.withLock { state in
            state.users[user.id] = user
            state.accessTokens[tokens.accessToken] = user.id
            state.refreshTokens[tokens.refreshToken] = user.id
        }
        initialSession = StoredSession(userID: UserAccount.ID(user.id), kind: .registered, tokens: tokens)
    }

    public var routes: [FixtureTransport.Route] {
        [
            .init(.post, "/auth/guest") { _ in self.guest() },
            .init(.post, "/auth/refresh") { self.refresh(Self.body($0)) },
            .init(.post, "/auth/otp/start") { self.startOtp(Self.body($0)) },
            .init(.post, "/auth/otp/verify") { self.verifyOtp(Self.body($0), bearer: Self.bearer($0)) },
            .init(.get, "/me") { self.me(bearer: Self.bearer($0)) },
            .init(.patch, "/me") { self.updateMe(Self.body($0), bearer: Self.bearer($0)) },
            .init(.put, AuthRequests.avatarPath) { self.setAvatar($0, bearer: Self.bearer($0)) },
            .init(.delete, AuthRequests.avatarPath) { self.deleteAvatar(bearer: Self.bearer($0)) },
            .init(.post, "/auth/logout") { self.logout(bearer: Self.bearer($0)) },
            .init(.delete, "/me") { self.deleteMe(bearer: Self.bearer($0)) },
            .init(.get, "/me/consents") { self.consents(bearer: Self.bearer($0)) },
            .init(.put, "/me/consents") { self.recordConsent(Self.body($0), bearer: Self.bearer($0)) },
        ]
    }

    // MARK: - Uç noktalar

    private func guest() -> FixtureTransport.Response {
        let user = User(id: UUID().uuidString.lowercased(), kind: .guest, createdAt: .now)
        state.withLock { $0.users[user.id] = user }
        return .json(201, sessionJSON(for: user.id, isNewUser: true))
    }

    private func refresh(_ body: [String: Any]) -> FixtureTransport.Response {
        guard let token = body["refresh_token"] as? String,
            let userID = state.withLock({ $0.refreshTokens.removeValue(forKey: token) })
        else { return .error(401, code: "invalid_refresh_token") }
        let tokens = issueTokens(for: userID)
        return .json(200, #"{"tokens":\#(Self.tokensJSON(tokens))}"#)
    }

    private func startOtp(_ body: [String: Any]) -> FixtureTransport.Response {
        guard let phone = body["phone"] as? String, Self.isE164(phone) else {
            return .error(422, code: "validation_failed")
        }
        let id = UUID().uuidString.lowercased()
        state.withLock { $0.challenges[id] = phone }
        return .json(200, #"{"challenge_id":"\#(id)","expires_in_s":300,"resend_after_s":60}"#)
    }

    private func verifyOtp(_ body: [String: Any], bearer: String?) -> FixtureTransport.Response {
        guard let id = body["challenge_id"] as? String, let code = body["code"] as? String,
            code == Self.validCode,
            let phone = state.withLock({ $0.challenges.removeValue(forKey: id) })
        else { return .error(400, code: "invalid_code") }
        let (userID, isNewUser) = signIn(phone: phone, bearer: bearer)
        return .json(200, sessionJSON(for: userID, isNewUser: isNewUser))
    }

    private func me(bearer: String?) -> FixtureTransport.Response {
        guard let user = user(for: bearer) else { return .error(401, code: "invalid_token") }
        return .json(200, Self.userJSON(user))
    }

    /// Ad kuralları `FixtureNameUpdate`'te (sözleşmedeki `PATCH /me` açıklaması).
    private func updateMe(_ body: [String: Any], bearer: String?) -> FixtureTransport.Response {
        guard let user = user(for: bearer) else { return .error(401, code: "invalid_token") }
        guard user.kind == .registered else { return .error(403, code: "registration_required") }
        let names: FixtureNameUpdate.Names
        switch FixtureNameUpdate.apply(body, to: FixtureNameUpdate.Names(user)) {
        case .success(let result): names = result
        case .failure(let rejection): return .error(422, code: "validation_failed", field: rejection.field)
        }
        let updated = state.withLock { state -> User in
            state.users[user.id]?.fullName = names.full
            state.users[user.id]?.givenName = names.given
            state.users[user.id]?.familyName = names.family
            return state.users[user.id] ?? user
        }
        return .json(200, Self.userJSON(updated))
    }

    private func logout(bearer: String?) -> FixtureTransport.Response {
        guard let user = user(for: bearer) else { return .error(401, code: "invalid_token") }
        state.withLock { Self.revokeTokens(of: user.id, in: &$0) }
        return FixtureTransport.Response(status: 204, body: Data())
    }

    private func deleteMe(bearer: String?) -> FixtureTransport.Response {
        guard let user = user(for: bearer) else { return .error(401, code: "invalid_token") }
        state.withLock { state in
            Self.revokeTokens(of: user.id, in: &state)
            state.users[user.id] = nil
        }
        return FixtureTransport.Response(status: 204, body: Data())
    }

    private func consents(bearer: String?) -> FixtureTransport.Response {
        guard let user = user(for: bearer) else { return .error(401, code: "invalid_token") }
        let items = user.consents.sorted { $0.key < $1.key }.map { Self.consentObject(kind: $0.key, $0.value) }
        return .json(200, Self.json(["consents": items]))
    }

    /// Misafir de kaydedebilir; tür başına tek kayıt, yenisi eskisinin yerini alır.
    private func recordConsent(_ body: [String: Any], bearer: String?) -> FixtureTransport.Response {
        guard let user = user(for: bearer) else { return .error(401, code: "invalid_token") }
        guard let kind = body["kind"] as? String, ConsentKind(rawValue: kind) != nil,
            let version = body["version"] as? String, (1...32).contains(version.count),
            let accepted = body["accepted"] as? Bool
        else { return .error(422, code: "validation_failed") }
        let record = ConsentRecord(version: version, accepted: accepted, recordedAt: .now)
        state.withLock { $0.users[user.id]?.consents[kind] = record }
        return .json(200, Self.json(Self.consentObject(kind: kind, record)))
    }

    // MARK: - Durum

    /// Kayıtlı ve adlı hesap; rızaları senaryoya göre.
    private static func registeredUser(phone: String, consents: ConsentScenario) -> User {
        let version = consents == .current ? consentVersion : "2026-01"
        let record = ConsentRecord(version: version, accepted: true, recordedAt: .now)
        return User(
            id: UUID().uuidString.lowercased(), kind: .registered, phone: phone, fullName: Self.registeredName,
            createdAt: .now, consents: [ConsentKind.terms.rawValue: record, ConsentKind.privacy.rawValue: record])
    }

    /// Senaryoya göre hesabı bulur ya da misafiri dönüştürür; misafirin token'ları geçersizleşir.
    private func signIn(phone: String, bearer: String?) -> (userID: String, isNewUser: Bool) {
        state.withLock { state in
            let guestID = bearer.flatMap { state.accessTokens[$0] }
            if let guestID { Self.revokeTokens(of: guestID, in: &state) }
            if let existing = state.users.values.first(where: { $0.phone == phone }) {
                return (existing.id, false)
            }
            if scenario != .newUser {
                let user = Self.registeredUser(phone: phone, consents: consentScenario)
                state.users[user.id] = user
                return (user.id, false)
            }
            let id = guestID ?? UUID().uuidString.lowercased()
            state.users[id] = User(
                id: id, kind: .registered, phone: phone, fullName: nil,
                createdAt: state.users[id]?.createdAt ?? .now, consents: state.users[id]?.consents ?? [:])
            return (id, true)
        }
    }

    func user(for bearer: String?) -> User? {
        state.withLock { state in
            bearer.flatMap { state.accessTokens[$0] }.flatMap { state.users[$0] }
        }
    }

    private func issueTokens(for userID: String) -> SessionTokens {
        let tokens = Self.newTokens()
        state.withLock { state in
            state.accessTokens[tokens.accessToken] = userID
            state.refreshTokens[tokens.refreshToken] = userID
        }
        return tokens
    }

    private static func revokeTokens(of userID: String, in state: inout State) {
        state.accessTokens = state.accessTokens.filter { $0.value != userID }
        state.refreshTokens = state.refreshTokens.filter { $0.value != userID }
    }

    private static func newTokens() -> SessionTokens {
        SessionTokens(
            accessToken: "fixture-access-\(UUID().uuidString)", accessExpiresAt: .now.addingTimeInterval(3600),
            refreshToken: "fixture-refresh-\(UUID().uuidString)",
            refreshExpiresAt: .now.addingTimeInterval(30 * 24 * 3600))
    }

    // MARK: - JSON

    private func sessionJSON(for userID: String, isNewUser: Bool) -> String {
        let tokens = issueTokens(for: userID)
        let user = state.withLock { $0.users[userID] }
        let userJSON = user.map(Self.userJSON) ?? "null"
        return #"{"user":\#(userJSON),"tokens":\#(Self.tokensJSON(tokens)),"is_new_user":\#(isNewUser)}"#
    }

    static func userJSON(_ user: User) -> String {
        let object: [String: Any] = [
            "id": user.id, "kind": user.kind.rawValue, "phone": user.phone ?? NSNull(),
            "full_name": user.fullName ?? NSNull(), "given_name": user.givenName ?? NSNull(),
            "family_name": user.familyName ?? NSNull(), "avatar_url": user.avatarURL?.absoluteString ?? NSNull(),
            "locale": "tr", "created_at": user.createdAt.formatted(.iso8601),
        ]
        return json(object)
    }

    private static func consentObject(kind: String, _ record: ConsentRecord) -> [String: Any] {
        [
            "kind": kind, "version": record.version, "accepted": record.accepted,
            "recorded_at": record.recordedAt.formatted(.iso8601),
        ]
    }

    private static func tokensJSON(_ tokens: SessionTokens) -> String {
        json([
            "access_token": tokens.accessToken, "access_expires_at": tokens.accessExpiresAt.formatted(.iso8601),
            "refresh_token": tokens.refreshToken, "refresh_expires_at": tokens.refreshExpiresAt.formatted(.iso8601),
        ])
    }

    private static func json(_ object: [String: Any]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
            let json = String(bytes: data, encoding: .utf8)
        else { return "{}" }
        return json
    }

    private static func body(_ request: URLRequest) -> [String: Any] {
        request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
    }

    static func bearer(_ request: URLRequest) -> String? {
        let prefix = "Bearer "
        guard let value = request.value(forHTTPHeaderField: "Authorization"), value.hasPrefix(prefix) else {
            return nil
        }
        return String(value.dropFirst(prefix.count))
    }

    /// E.164: `+`, sıfırla başlamayan 8–15 hane. Sözleşmede desen yok (yalnızca "E.164" açıklaması).
    private static func isE164(_ phone: String) -> Bool {
        phone.wholeMatch(of: #/\+[1-9][0-9]{7,14}/#) != nil
    }
}

/// Fixture kipinin oturum deposu: bellekte; Keychain'e yazılmaz.
public final class InMemorySessionStore: SessionStoring {
    private let stored: OSAllocatedUnfairLock<StoredSession?>

    public init(_ session: StoredSession? = nil) {
        stored = OSAllocatedUnfairLock(initialState: session)
    }

    public func load() -> StoredSession? {
        stored.withLock { $0 }
    }

    public func save(_ session: StoredSession) throws {
        stored.withLock { $0 = session }
    }

    public func clear() throws {
        stored.withLock { $0 = nil }
    }
}
#endif
