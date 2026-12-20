import Foundation
import Observation
import OnsarjDomain

/// Kayıttaki rıza (ad adımı): kullanım şartları ve aydınlatma metni.
///
/// Onay kutusu yoktur: "Hesabı oluştur"a dokunmak şartların kabulü sayılır ve düğmenin altındaki not bunu belgelerin
/// bağlantılarıyla söyler (`SignUpConsentNotice`). Pazarlama izni kayıtta sorulmaz; Ayarlar → Gizlilik ve veri'de
/// açılır, kaydı olmayan izin kapalı sayılır. Yapılandırmada belge yoksa not görünmez ve kayıt bir şey yazmaz.
@MainActor
@Observable
final class ConsentAgreementModel {
    /// Kabulü zorunlu belgeler, yapılandırmadaki sırayla.
    private(set) var required: [LegalDocument] = []

    @ObservationIgnored private let services: ConsentServices

    init(services: ConsentServices) {
        self.services = services
    }

    /// Belgeleri yapılandırmadan okur.
    func load() async {
        required = await services.documents().filter(\.kind.isRequired)
    }

    /// Kabulü kaydeder; biri bile kaydedilemezse `false`.
    func record() async -> Bool {
        do {
            for document in required {
                _ = try await services.repository.record(document, accepted: true)
            }
            return true
        } catch {
            return false
        }
    }
}
