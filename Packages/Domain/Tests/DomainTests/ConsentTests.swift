import Foundation
import OnsarjDomain
import Testing

@Suite("Rızalar: onay bekleyen belgeler")
struct ConsentTests {
    private let url = URL(fileURLWithPath: "/legal")
    private let date = Date(timeIntervalSince1970: 0)

    private var documents: [LegalDocument] {
        [
            LegalDocument(kind: .terms, version: "2026-11", url: url),
            LegalDocument(kind: .privacy, version: "2026-11", url: url),
            LegalDocument(kind: .marketing, version: "2026-11", url: url),
        ]
    }

    private func consent(_ kind: ConsentKind, _ version: String, accepted: Bool = true) -> Consent {
        Consent(kind: kind, version: version, accepted: accepted, recordedAt: date)
    }

    @Test("Kaydı olmayan zorunlu belgeler onay bekler; pazarlama beklemez")
    func noConsents() {
        let pending = LegalDocument.pendingAcceptance(of: documents, given: [])
        #expect(pending.map(\.kind) == [.terms, .privacy])
    }

    @Test("Güncel sürümler kabul edilmişse bekleyen yok; pazarlama reddi fark etmez")
    func allAccepted() {
        let consents = [
            consent(.terms, "2026-11"), consent(.privacy, "2026-11"), consent(.marketing, "2026-11", accepted: false),
        ]
        #expect(LegalDocument.pendingAcceptance(of: documents, given: consents).isEmpty)
    }

    @Test("Eski sürümü kabul etmiş ya da reddetmişse yeniden onay bekler")
    func outdatedOrRejected() {
        let consents = [consent(.terms, "2026-01"), consent(.privacy, "2026-11", accepted: false)]
        let pending = LegalDocument.pendingAcceptance(of: documents, given: consents)
        #expect(pending.map(\.kind) == [.terms, .privacy])
    }

    @Test("Yapılandırmada belge yoksa onay beklenmez")
    func noDocuments() {
        #expect(LegalDocument.pendingAcceptance(of: [], given: []).isEmpty)
    }
}
