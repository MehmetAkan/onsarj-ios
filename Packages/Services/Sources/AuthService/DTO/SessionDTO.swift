import Foundation

/// Şema: `Session` (`POST /auth/guest`, `POST /auth/otp/verify` yanıtı).
struct SessionDTO: Decodable, Sendable {
    let user: UserDTO
    let tokens: TokensDTO
    let isNewUser: Bool

    enum CodingKeys: String, CodingKey {
        case user
        case tokens
        case isNewUser = "is_new_user"
    }
}

/// Şema: `User`. `locale`, `support_code`, `email` kullanılmaz. `avatar_url` tam ya da API köküne göreli olabilir.
struct UserDTO: Decodable, Sendable {
    let id: String
    /// `guest` | `registered`; tanınmayan değer eşlemede hata olur (hangi oturumun açıldığı bilinemez).
    let kind: String
    /// E.164; misafirde `null`.
    let phone: String?
    let fullName: String?
    /// Ad; yalnızca ayrı verildiyse dolu (eski hesapta `null`, o zaman `full_name` gösterilir).
    let givenName: String?
    let familyName: String?
    let avatarURL: String?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case kind
        case phone
        case fullName = "full_name"
        case givenName = "given_name"
        case familyName = "family_name"
        case avatarURL = "avatar_url"
        case createdAt = "created_at"
    }
}

/// Şema: `Tokens`. Tarihler RFC 3339 (`APIJSON`).
struct TokensDTO: Decodable, Sendable {
    let accessToken: String
    let accessExpiresAt: Date
    let refreshToken: String
    let refreshExpiresAt: Date

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case accessExpiresAt = "access_expires_at"
        case refreshToken = "refresh_token"
        case refreshExpiresAt = "refresh_expires_at"
    }
}

/// `POST /auth/refresh` istek gövdesi (belgede adsız şema).
struct RefreshRequestDTO: Encodable, Sendable {
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case refreshToken = "refresh_token"
    }
}

/// `POST /auth/refresh` yanıtı (belgede adsız şema): `{ "tokens": Tokens }`.
struct RefreshResponseDTO: Decodable, Sendable {
    let tokens: TokensDTO

    enum CodingKeys: String, CodingKey {
        case tokens
    }
}
