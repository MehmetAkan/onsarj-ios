import OnsarjDomain

/// Rıza ekranlarının kaynakları: güncel yasal belgeler (`AppConfig.legalDocuments`, B-24) ve kullanıcının kayıtları.
///
/// Yapılandırmada belge yoksa (backend alanı göndermiyor ya da yapılandırma hiç alınamadı) rıza ekranları gösterilmez.
public struct ConsentServices: Sendable {
    let appConfig: any AppConfigProviding
    let repository: any ConsentRepository

    public init(appConfig: any AppConfigProviding, repository: any ConsentRepository) {
        self.appConfig = appConfig
        self.repository = repository
    }

    /// Güncel yasal belgeler; yapılandırma yoksa boş.
    func documents() async -> [LegalDocument] {
        await appConfig.currentConfig()?.legalDocuments ?? []
    }

    /// Kullanıcının henüz güncel sürümünü kabul etmediği zorunlu belgeler ("Şartlar güncellendi" onayı).
    ///
    /// Kayıtlar okunamazsa (bağlantı yok, oturum yok) boş döner: onay bir sonraki açılışta yeniden denenir, kullanıcı
    /// ağ hatası yüzünden engellenmez (CLAUDE.md 5.5).
    public func pendingDocuments() async -> [LegalDocument] {
        let documents = await documents()
        guard !documents.isEmpty, let consents = try? await repository.consents() else { return [] }
        return LegalDocument.pendingAcceptance(of: documents, given: consents)
    }
}
