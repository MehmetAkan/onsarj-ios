import Networking

/// Kimlik ve hesap uç noktaları (`Docs/Backend/onsarj-api.json`, "Kimlik").
enum AuthRequests {
    /// `POST /auth/guest` → `201 Session`. `security: []`.
    static let guest = APIRequest<SessionDTO>(method: .post, path: "/auth/guest", requiresAuthorization: false)

    /// `POST /auth/refresh` → `200 { tokens }`; `401 invalid_refresh_token` oturumun bittiğini söyler. `security: []`.
    static func refresh(_ refreshToken: String) throws -> APIRequest<RefreshResponseDTO> {
        try APIRequest(
            method: .post, path: "/auth/refresh", jsonBody: RefreshRequestDTO(refreshToken: refreshToken),
            requiresAuthorization: false)
    }

    /// `POST /auth/otp/start` → `200 OtpChallenge`. `security: []`.
    static func startOtp(phone: String) throws -> APIRequest<OtpChallengeDTO> {
        try APIRequest(
            method: .post, path: "/auth/otp/start", jsonBody: OtpStartRequestDTO(phone: phone),
            requiresAuthorization: false)
    }

    /// `POST /auth/otp/verify` → `200 Session`. Misafir token'ıyla gönderilir: numara yeniyse misafirin kayıtları
    /// hesaba taşınır.
    static func verifyOtp(challengeID: String, code: String) throws -> APIRequest<SessionDTO> {
        try APIRequest(
            method: .post, path: "/auth/otp/verify",
            jsonBody: OtpVerifyRequestDTO(challengeID: challengeID, code: code))
    }

    /// `GET /me` → `200 User`.
    static let me = APIRequest<UserDTO>(method: .get, path: "/me")

    /// `PATCH /me` → `200 User`; misafirde `403 registration_required`.
    static func updateName(_ fullName: String) throws -> APIRequest<UserDTO> {
        try APIRequest(method: .patch, path: "/me", jsonBody: UpdateMeRequestDTO(fullName: fullName))
    }

    /// `POST /auth/logout` → `204`.
    static let logout = APIRequest<EmptyResponse>(method: .post, path: "/auth/logout")

    /// `DELETE /me` → `204`.
    static let deleteMe = APIRequest<EmptyResponse>(method: .delete, path: "/me")

    /// `GET /me/consents` → `200 { consents }`. Misafir de okuyabilir.
    static let consents = APIRequest<ConsentListDTO>(method: .get, path: "/me/consents")

    /// `PUT /me/consents` → `200 Consent`; geçersiz gövdede `422`.
    static func recordConsent(_ body: RecordConsentRequestDTO) throws -> APIRequest<ConsentDTO> {
        try APIRequest(method: .put, path: "/me/consents", jsonBody: body)
    }
}
