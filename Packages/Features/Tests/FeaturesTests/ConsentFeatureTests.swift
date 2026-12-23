import Foundation
import OnsarjDomain
import Testing

@testable import AuthFeature
@testable import ProfileFeature

/// Rıza deposu: kayıtları bellekte tutar; `fails` iken her istekte hata verir.
private actor RecordingConsents: ConsentRepository {
    struct Failure: Error {}

    private(set) var recorded: [Consent] = []
    private var stored: [Consent]
    private let fails: Bool

    init(_ stored: [Consent] = [], fails: Bool = false) {
        self.stored = stored
        self.fails = fails
    }

    func consents() async throws -> [Consent] {
        if fails { throw Failure() }
        return stored
    }

    func record(_ document: LegalDocument, accepted: Bool) async throws -> Consent {
        if fails { throw Failure() }
        let consent = Consent(kind: document.kind, version: document.version, accepted: accepted, recordedAt: .now)
        recorded.append(consent)
        stored.removeAll { $0.kind == document.kind }
        stored.append(consent)
        return consent
    }
}

private struct DocumentsConfig: AppConfigProviding {
    var documents = ConsentTestDocuments.all

    func currentConfig() async -> AppConfig? {
        AppConfig(
            features: [:], limits: [:],
            planning: AppConfig.Planning(defaultMinSOCFraction: 0.1, defaultMaxChargeSOCFraction: 0.8, maxViaPoints: 5),
            connectorTypes: [], placeCategories: [], legalDocuments: documents)
    }

    func refresh() async {}
}

private enum ConsentTestDocuments {
    static let all = ConsentKind.allCases.map { kind in
        LegalDocument(kind: kind, version: "2026-11", url: URL(fileURLWithPath: "/\(kind.rawValue)"))
    }
}

@MainActor
@Suite("Rızalar: kayıttaki onay")
struct ConsentAgreementTests {
    @Test("Kayıtta yalnızca zorunlu belgeler kabul olarak yazılır; pazarlama izni sorulmaz")
    func recordsRequiredOnly() async {
        let repository = RecordingConsents()
        let agreement = ConsentAgreementModel(
            services: ConsentServices(appConfig: DocumentsConfig(), repository: repository))
        await agreement.load()
        #expect(agreement.required.map(\.kind) == [.terms, .privacy])
        #expect(await agreement.record())
        let recorded = await repository.recorded
        #expect(recorded.map(\.kind) == [.terms, .privacy])
        #expect(recorded.allSatisfy { $0.accepted })
    }

    @Test("Yapılandırmada belge yoksa kayıt bir şey yazmaz")
    func noDocuments() async {
        let repository = RecordingConsents()
        let agreement = ConsentAgreementModel(
            services: ConsentServices(appConfig: DocumentsConfig(documents: []), repository: repository))
        await agreement.load()
        #expect(agreement.required.isEmpty)
        #expect(await agreement.record())
        #expect(await repository.recorded.isEmpty)
    }

    @Test("Rıza kaydedilemezse ad kaydedilmez ve hata gösterilir")
    func recordFailureStopsSave() async {
        let agreement = ConsentAgreementModel(
            services: ConsentServices(appConfig: DocumentsConfig(), repository: RecordingConsents(fails: true)))
        await agreement.load()
        var savedName: PersonName?
        let model = NameEntryModel(firstName: "Ayşe", lastName: "Kaya", agreement: agreement) { name in
            savedName = name
            return true
        }
        #expect(model.canContinue, "Onay kutusu yok; ad girilince hesap oluşturulabilir")
        await model.save()
        #expect(savedName == nil)
        #expect(model.saveFailure != nil)
    }

    @Test("Nottaki yer tutucu adres yapılandırmadaki belgeye çevrilir; bilinmeyen adres açılmaz")
    func noticeLinks() throws {
        let documents = ConsentTestDocuments.all
        func document(_ address: String) throws -> LegalDocument? {
            SignUpConsentNotice.document(for: try #require(URL(string: address)), in: documents)
        }
        #expect(try document("onsarj-legal://terms")?.kind == .terms)
        #expect(try document("onsarj-legal://other") == nil)
        #expect(try document("https://terms") == nil)
    }

    @Test("Not yalnızca yapılandırmadaki belgeleri anar")
    func noticeMentionsDefinedDocumentsOnly() {
        let terms = ConsentTestDocuments.all.filter { $0.kind == .terms }
        let privacy = ConsentTestDocuments.all.filter { $0.kind == .privacy }
        #expect(SignUpConsentNotice.key(for: ConsentTestDocuments.all) == "consent.signup.notice")
        #expect(SignUpConsentNotice.key(for: terms) == "consent.signup.notice.terms")
        #expect(SignUpConsentNotice.key(for: privacy) == "consent.signup.notice.privacy")
    }
}

@MainActor
@Suite("Rızalar: şartlar güncellendi")
struct ConsentUpdateTests {
    @Test("Belge listesi boşsa onay beklenmez ve hiçbir kayıt yazılmaz")
    func emptyListAsksNothing() async {
        let repository = RecordingConsents()
        let services = ConsentServices(appConfig: DocumentsConfig(documents: []), repository: repository)
        #expect(await services.pendingDocuments().isEmpty)
        #expect(await repository.recorded.isEmpty)
    }

    @Test("Eski sürümü kabul eden kullanıcıda zorunlu belgeler bekler; kayıtlar okunamazsa bir şey beklemez")
    func pendingDocuments() async {
        let old = Consent(kind: .terms, version: "2026-01", accepted: true, recordedAt: .now)
        let services = ConsentServices(appConfig: DocumentsConfig(), repository: RecordingConsents([old]))
        #expect(await services.pendingDocuments().map(\.kind) == [.terms, .privacy])

        let offline = ConsentServices(appConfig: DocumentsConfig(), repository: RecordingConsents(fails: true))
        #expect(await offline.pendingDocuments().isEmpty)
    }

    @Test("Kabul her belgeyi kaydeder; başarısızsa hata gösterilir")
    func accept() async {
        let documents = Array(ConsentTestDocuments.all.prefix(2))
        let repository = RecordingConsents()
        let model = ConsentUpdateModel(documents: documents, repository: repository)
        #expect(await model.accept())
        #expect(await repository.recorded.count == 2)

        let failing = ConsentUpdateModel(documents: documents, repository: RecordingConsents(fails: true))
        #expect(await !failing.accept())
        #expect(failing.failure?.kind == .accept)
    }

    @Test("Çıkış başarısızsa hata gösterilir")
    func signOutFailure() async {
        let model = ConsentUpdateModel(documents: [], repository: RecordingConsents())
        await model.signOut { false }
        #expect(model.failure?.kind == .signOut)
    }
}

@MainActor
@Suite("Rızalar: pazarlama izni")
struct MarketingConsentTests {
    @Test("Kayıttaki değer okunur; değişiklik kaydedilir, kaydedilemezse geri döner")
    func toggle() async {
        let accepted = Consent(kind: .marketing, version: "2026-11", accepted: true, recordedAt: .now)
        let model = MarketingConsentModel(appConfig: DocumentsConfig(), repository: RecordingConsents([accepted]))
        await model.load()
        #expect(model.document != nil)
        #expect(model.isOn)
        await model.set(false)
        #expect(!model.isOn)

        let failing = MarketingConsentModel(appConfig: DocumentsConfig(), repository: RecordingConsents(fails: true))
        await failing.load()
        #expect(failing.document == nil, "Kayıt okunamazsa anahtar gizli")
    }

    @Test("Kaydedilemezse eski değere döner ve hata gösterilir")
    func revertsOnFailure() async {
        let repository = FlakyConsents()
        let model = MarketingConsentModel(appConfig: DocumentsConfig(), repository: repository)
        await model.load()
        await model.set(true)
        #expect(!model.isOn)
        #expect(model.failure != nil)
    }
}

/// Okuma başarılı, yazma başarısız.
private struct FlakyConsents: ConsentRepository {
    struct Failure: Error {}

    func consents() async throws -> [Consent] { [] }

    func record(_ document: LegalDocument, accepted: Bool) async throws -> Consent {
        throw Failure()
    }
}
