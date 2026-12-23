/// Kullanıcının rıza kayıtları (`GET`/`PUT /me/consents`): hangi metin sürümünü ne zaman kabul ettiğinin kanıtı.
///
/// Misafir de kaydedebilir; hesaba dönüşünce kayıtlar korunur. Hatalar `ConsentRepositoryError`'dır; ağ hataları
/// ayrıca fırlatılabilir.
public protocol ConsentRepository: Sendable {
    /// Kayıtlı rızalar; tür başına en çok bir kayıt.
    func consents() async throws -> [Consent]

    /// Belgenin sürümü için kararı kaydeder; aynı türün önceki kaydının yerini alır.
    func record(_ document: LegalDocument, accepted: Bool) async throws -> Consent
}

/// Rıza deposunun hataları.
public enum ConsentRepositoryError: Error, Sendable, Equatable {
    /// Oturum yok veya sona ermiş (`401`).
    case notSignedIn
    /// Sunucu kaydı reddetti (`422`; ör. geçersiz sürüm).
    case rejected
}
