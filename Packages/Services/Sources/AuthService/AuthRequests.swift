import Foundation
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

    /// `PATCH /me` → `200 User`, ad ve soyad ayrı; `422` alanı `given_name` (ad boş ya da birlikte 80'i aşıyor).
    static func updateName(given: String, family: String) throws -> APIRequest<UserDTO> {
        try APIRequest(
            method: .patch, path: "/me", jsonBody: UpdateNameRequestDTO(givenName: given, familyName: family))
    }

    /// `PUT /me/avatar` → `200 User`; tek `image` alanlı çok parçalı form, JPEG. Hatalar: `413 image_too_large`,
    /// `415 unsupported_image_type`, `429`, `503 avatar_busy`.
    static func setAvatar(jpeg: Data) -> APIRequest<UserDTO> {
        var form = MultipartForm()
        form.appendFile(name: avatarField, filename: "avatar.jpg", mimeType: "image/jpeg", data: jpeg)
        return APIRequest(method: .put, path: avatarPath, form: form)
    }

    /// `DELETE /me/avatar` → `200 User` (`avatar_url` `null`); fotoğraf yoksa da `200`.
    static let deleteAvatar = APIRequest<UserDTO>(method: .delete, path: avatarPath)

    static let avatarPath = "/me/avatar"
    static let avatarField = "image"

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
