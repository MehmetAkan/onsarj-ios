import Foundation
import OnsarjDomain

/// Hesap kaydı Domain modeline eşlenemedi.
struct AccountMappingError: Error, Equatable {
    /// Hatalı alanın JSON adı.
    let field: AccountDTO.CodingKeys
}

/// Backend'in hesap kaydını (`AccountDTO`) Domain modeline (`UserAccount`) çevirir.
///
/// - `id`, `supportId`, `fullName`, `phoneNumber`, `createdAt` zorunludur; boşsa da hata.
/// - `supportId` yalnızca rakamlardan, `phoneNumber` `+` ve rakamlardan (E.164) oluşmalıdır.
/// - `createdAt` ISO 8601 olmalıdır.
/// - Boş `email` e-posta yok sayılır.
enum AccountMapper {
    static func account(from data: Data) throws -> UserAccount {
        try account(from: JSONDecoder().decode(AccountDTO.self, from: data))
    }

    static func account(from dto: AccountDTO) throws -> UserAccount {
        let id = try required(dto.id, .id)
        let supportID = try required(dto.supportId, .supportId)
        guard supportID.allSatisfy(\.isASCIIDigit) else { throw AccountMappingError(field: .supportId) }
        let phone = try required(dto.phoneNumber, .phoneNumber)
        guard isE164(phone) else { throw AccountMappingError(field: .phoneNumber) }
        let created = try required(dto.createdAt, .createdAt)
        guard let createdAt = try? Date(created, strategy: .iso8601) else {
            throw AccountMappingError(field: .createdAt)
        }
        let email = dto.email.flatMap { $0.isEmpty ? nil : $0 }
        return UserAccount(
            id: UserAccount.ID(id),
            supportID: supportID,
            fullName: try required(dto.fullName, .fullName),
            phoneNumber: phone,
            email: email,
            createdAt: createdAt
        )
    }

    /// `+` ve ardından 8…15 rakam.
    private static func isE164(_ value: String) -> Bool {
        guard value.first == "+" else { return false }
        let digits = value.dropFirst()
        return (8...15).contains(digits.count) && digits.allSatisfy(\.isASCIIDigit)
    }

    private static func required(_ value: String?, _ field: AccountDTO.CodingKeys) throws -> String {
        guard let value, !value.isEmpty else { throw AccountMappingError(field: field) }
        return value
    }
}

extension Character {
    fileprivate var isASCIIDigit: Bool {
        isASCII && isNumber
    }
}
