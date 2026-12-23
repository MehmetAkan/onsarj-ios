import Foundation
import OnsarjDomain
import Testing

@testable import ProfileFeature

@Suite("Hesap: alan düzenleme")
struct AccountFieldEditorTests {
    @Test("E-posta: boş bırakmak kaldırmaktır; geçersiz adres hata gösterir")
    func email() {
        var added = AccountFieldEditor(field: .email, initialValue: "")
        #expect(!added.canSave)
        added.text = "ayse@"
        #expect(added.showsError)
        #expect(!added.canSave)
        added.text = "ayse@example.com"
        #expect(added.canSave)

        var removed = AccountFieldEditor(field: .email, initialValue: "ayse@example.com")
        removed.text = ""
        #expect(removed.isValid)
        #expect(removed.canSave)
    }
}

@Suite("Ayarlar: dış bağlantı adresleri")
struct SettingsLinksTests {
    @Test("Geçerli http(s) adresleri okunur")
    func validURLs() {
        let links = SettingsLinks(infoDictionary: [
            SettingsLinks.Key.support: "https://example.com/support",
            SettingsLinks.Key.privacyPolicy: " http://example.com/privacy ",
            SettingsLinks.Key.termsOfUse: "HTTPS://example.com/terms",
        ])
        #expect(links.support == URL(string: "https://example.com/support"))
        #expect(links.privacyPolicy == URL(string: "http://example.com/privacy"))
        #expect(links.termsOfUse == URL(string: "HTTPS://example.com/terms"))
    }

    @Test(
        "Eksik, boş veya geçersiz adres yok sayılır",
        arguments: [
            nil, "", "   ", "example.com", "https://", "mailto:destek@example.com", "ftp://example.com", "https:",
        ]
    )
    func invalidURL(_ value: String?) {
        let info: [String: Any] = value.map { [SettingsLinks.Key.support: $0] } ?? [:]
        #expect(SettingsLinks(infoDictionary: info).support == nil)
    }

    @Test("Değer dizge değilse yok sayılır")
    func nonStringValue() {
        #expect(SettingsLinks(infoDictionary: [SettingsLinks.Key.termsOfUse: 42]).termsOfUse == nil)
    }
}

@Suite("Hesap: model")
@MainActor
struct AccountModelTests {
    @Test("Yüklenir; kaydetme hesabı günceller; e-postanın boş kaydı kaldırmadır")
    func loadAndSave() async {
        let repository = ScriptedAccountRepository()
        let model = AccountModel(repository: repository)
        await model.load()
        #expect(model.phase == .loaded)

        await model.saveName(PersonName(first: "Ayşe", last: "Kaya"))
        #expect(model.account?.fullName == "Ayşe Kaya")
        await model.save(.email, value: "")
        #expect(await repository.emailRequests == [nil])
        #expect(model.failure == nil)
    }

    @Test("Okuma başarısızsa hata hali; başarısız işlemler hata bildirimi açar ve false döner")
    func failures() async {
        let repository = ScriptedAccountRepository(fails: true)
        let model = AccountModel(repository: repository)
        await model.load()
        #expect(model.phase == .failed)

        await model.saveName(PersonName(first: "Ayşe", last: "Kaya"))
        #expect(model.failure?.kind == .save)
        #expect(await model.signOut() == false)
        #expect(model.failure?.kind == .signOut)
        #expect(await model.deleteAccount() == false)
        #expect(model.failure?.kind == .delete)
        #expect(!model.isEndingSession)
    }

    @Test("Çıkış ve silme başarılıysa true döner")
    func endSession() async {
        let model = AccountModel(repository: ScriptedAccountRepository())
        #expect(await model.signOut())
        #expect(await model.deleteAccount())
        #expect(model.failure == nil)
    }
}

@Suite("Profili düzenle: model")
@MainActor
struct EditProfileModelTests {
    private func loadedAccount() async -> AccountModel {
        let model = AccountModel(repository: ScriptedAccountRepository())
        await model.load()
        return model
    }

    @Test("Kayıtlı ad iki alana ayrılır; değişmemiş ya da eksik ad kaydedilemez")
    func fieldsAndCanSave() async {
        let model = EditProfileModel(account: await loadedAccount())
        #expect(model.firstName == "Mehmet")
        #expect(model.lastName == "Yılmaz")
        #expect(!model.canSave, "Değişmemiş")

        model.updateLastName("")
        #expect(!model.canSave, "Soyad boş")

        model.updateLastName("Kaya")
        #expect(model.canSave)
    }

    @Test("Kaydetme ad ve soyadı ayrı gönderir ve true döner")
    func save() async {
        let repository = ScriptedAccountRepository()
        let account = AccountModel(repository: repository)
        await account.load()
        let model = EditProfileModel(account: account)
        model.updateFirstName("Ayşe Nur ")
        model.updateLastName(" Kaya")
        #expect(await model.save())
        #expect(await repository.nameRequests == [PersonName(first: "Ayşe Nur", last: "Kaya")])
        #expect(account.account?.fullName == "Ayşe Nur Kaya")
        #expect(!model.isSaving)
    }

    @Test("Ad ve soyad ayrı kayıtlıysa alanlar onlarla dolar; iki adlı soyad tahminle bölünmez")
    func separateNames() async {
        let account = AccountModel(
            repository: ScriptedAccountRepository(given: "Ayşe Nur", family: "Kaya Demir"))
        await account.load()
        let model = EditProfileModel(account: account)
        #expect(model.firstName == "Ayşe Nur")
        #expect(model.lastName == "Kaya Demir")
        #expect(!model.canSave)
    }

    @Test("Birleşik ad sınırı aşarsa uyarı ve Kaydet kapalı")
    func tooLong() async {
        let model = EditProfileModel(account: await loadedAccount())
        model.updateFirstName(String(repeating: "a", count: 60))
        model.updateLastName(String(repeating: "b", count: 30))
        #expect(model.isTooLong)
        #expect(!model.canSave)
    }
}

/// Hesap deposu: sabit hesap döner veya her istekte hata verir.
private actor ScriptedAccountRepository: AccountRepository {
    struct Failure: Error {}

    nonisolated let supportsEmail = true
    private let fails: Bool
    private var current = UserAccount(
        id: UserAccount.ID("usr_test"),
        supportID: "3052735",
        fullName: "Mehmet Yılmaz",
        phoneNumber: "+905321234567",
        email: "mehmet@example.com",
        createdAt: Date(timeIntervalSince1970: 0)
    )
    private(set) var emailRequests: [String?] = []
    private(set) var nameRequests: [PersonName] = []

    init(fails: Bool = false, given: String? = nil, family: String? = nil) {
        self.fails = fails
        if let given {
            current = UserAccount(
                id: current.id, supportID: current.supportID, fullName: "\(given) \(family ?? "")", givenName: given,
                familyName: family, phoneNumber: current.phoneNumber, email: current.email,
                createdAt: current.createdAt)
        }
    }

    func account() async throws -> UserAccount {
        if fails { throw Failure() }
        return current
    }

    func updateName(_ name: PersonName) async throws -> UserAccount {
        if fails { throw Failure() }
        nameRequests.append(name.normalized ?? name)
        current = UserAccount(
            id: current.id, supportID: current.supportID, fullName: name.fullName, givenName: name.normalized?.first,
            familyName: name.normalized?.last, phoneNumber: current.phoneNumber, email: current.email,
            createdAt: current.createdAt)
        return current
    }

    func updateEmail(_ email: String?) async throws -> UserAccount {
        if fails { throw Failure() }
        emailRequests.append(email)
        current = UserAccount(
            id: current.id, supportID: current.supportID, fullName: current.fullName, phoneNumber: current.phoneNumber,
            email: email, createdAt: current.createdAt)
        return current
    }

    func signOut() async throws {
        if fails { throw Failure() }
    }

    func deleteAccount() async throws {
        if fails { throw Failure() }
    }
}
