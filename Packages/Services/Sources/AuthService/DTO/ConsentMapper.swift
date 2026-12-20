import OnsarjDomain

/// `ConsentDTO` → `Consent`. Tanınmayan tür hata sayılmaz, atlanır (sözleşmenin genel kuralı).
enum ConsentMapper {
    static func consent(from dto: ConsentDTO) -> Consent? {
        guard let kind = ConsentKind(rawValue: dto.kind) else { return nil }
        return Consent(kind: kind, version: dto.version, accepted: dto.accepted, recordedAt: dto.recordedAt)
    }

    static func consents(from dto: ConsentListDTO) -> [Consent] {
        dto.consents.compactMap(consent(from:))
    }
}
