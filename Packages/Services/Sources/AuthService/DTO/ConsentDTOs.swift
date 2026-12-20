import Foundation

/// Şema: `Consent`. `kind` tanınmayan değerse eşlemede atlanır.
struct ConsentDTO: Decodable, Sendable {
    let kind: String
    let version: String
    let accepted: Bool
    let recordedAt: Date

    enum CodingKeys: String, CodingKey {
        case kind
        case version
        case accepted
        case recordedAt = "recorded_at"
    }
}

/// `GET /me/consents` yanıtı (belgede adsız şema).
struct ConsentListDTO: Decodable, Sendable {
    let consents: [ConsentDTO]

    enum CodingKeys: String, CodingKey {
        case consents
    }
}

/// `PUT /me/consents` istek gövdesi (belgede adsız şema). `version` 1–32 karakter.
struct RecordConsentRequestDTO: Encodable, Sendable {
    let kind: String
    let version: String
    let accepted: Bool

    enum CodingKeys: String, CodingKey {
        case kind
        case version
        case accepted
    }
}
