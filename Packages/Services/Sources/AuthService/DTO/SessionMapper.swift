import Foundation
import OnsarjDomain

/// Oturum ve kullanıcı DTO'larını Domain modeline çevirir.
enum SessionMapper {
    /// Yanıt Domain modeline çevrilemedi; `field` hangi alanın sorunlu olduğunu söyler (değer günlüğe yazılmaz).
    struct MappingError: Error, Equatable {
        let field: String
    }

    /// Kayıtlı hesap ad adımını gerektirir: yeni hesap ya da adı boş hesap (K-30).
    static func session(from dto: SessionDTO) throws(MappingError) -> StoredSession {
        let kind = try kind(dto.user.kind)
        let needsName = kind == .registered && (dto.isNewUser || isBlank(dto.user.fullName))
        return StoredSession(
            userID: UserAccount.ID(dto.user.id), kind: kind, tokens: tokens(from: dto.tokens), needsName: needsName)
    }

    static func tokens(from dto: TokensDTO) -> SessionTokens {
        SessionTokens(
            accessToken: dto.accessToken, accessExpiresAt: dto.accessExpiresAt,
            refreshToken: dto.refreshToken, refreshExpiresAt: dto.refreshExpiresAt)
    }

    /// Kayıtlı kullanıcının hesabı. Misafirin hesabı yoktur; telefon kayıtlı hesapta zorunludur.
    static func account(from dto: UserDTO) throws(MappingError) -> UserAccount {
        guard try kind(dto.kind) == .registered else { throw MappingError(field: "kind") }
        guard let phone = dto.phone, !phone.isEmpty else { throw MappingError(field: "phone") }
        return UserAccount(
            id: UserAccount.ID(dto.id), supportID: nil, fullName: nonBlank(dto.fullName),
            givenName: nonBlank(dto.givenName), familyName: nonBlank(dto.familyName), phoneNumber: phone, email: nil,
            createdAt: dto.createdAt)
    }

    private static func kind(_ value: String) throws(MappingError) -> StoredSession.Kind {
        guard let kind = StoredSession.Kind(rawValue: value) else { throw MappingError(field: "kind") }
        return kind
    }

    private static func nonBlank(_ value: String?) -> String? {
        isBlank(value) ? nil : value
    }

    private static func isBlank(_ value: String?) -> Bool {
        value?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true
    }
}
