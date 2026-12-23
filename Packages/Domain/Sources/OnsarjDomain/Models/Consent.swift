import Foundation

/// Rızanın türü (`PUT /me/consents` `kind`).
public enum ConsentKind: String, Sendable, Hashable, CaseIterable {
    /// Kullanım şartları; kayıt için zorunlu.
    case terms
    /// KVKK aydınlatma metni; okunduğunun bildirimi, kayıt için zorunlu.
    case privacy
    /// Kampanya ve duyuru iletişimi; isteğe bağlı açık rıza, varsayılan kapalı.
    case marketing

    /// Kabul edilmeden hesabın kullanılamadığı türler.
    public var isRequired: Bool {
        self != .marketing
    }
}

/// Kullanıcının bir belge sürümü için verdiği karar ve zamanı (şema: `Consent`). Tür başına tek kayıt tutulur.
public struct Consent: Sendable, Equatable {
    public let kind: ConsentKind
    /// Kabul edilen ya da reddedilen metnin sürümü (ör. `2026-11`).
    public let version: String
    public let accepted: Bool
    public let recordedAt: Date

    public init(kind: ConsentKind, version: String, accepted: Bool, recordedAt: Date) {
        self.kind = kind
        self.version = version
        self.accepted = accepted
        self.recordedAt = recordedAt
    }
}

/// Yasal belgenin güncel sürümü ve metnin adresi (`AppConfig.legal_documents`, B-24).
public struct LegalDocument: Sendable, Equatable {
    public let kind: ConsentKind
    public let version: String
    public let url: URL

    public init(kind: ConsentKind, version: String, url: URL) {
        self.kind = kind
        self.version = version
        self.url = url
    }

    /// Onay bekleyen zorunlu belgeler: kullanıcının bu belgenin **güncel sürümünü** kabul ettiğine dair kaydı yoksa
    /// (hiç kaydı yok, eski sürümü kabul etmiş ya da reddetmiş). İsteğe bağlı türler (pazarlama) hiçbir zaman onay
    /// beklemez. Sıra `documents`'taki gibidir.
    public static func pendingAcceptance(of documents: [LegalDocument], given consents: [Consent]) -> [LegalDocument] {
        documents.filter { document in
            document.kind.isRequired
                && !consents.contains { $0.kind == document.kind && $0.version == document.version && $0.accepted }
        }
    }
}
