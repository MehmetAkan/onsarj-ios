import Foundation
import OnsarjDomain
import Testing

@testable import ProfileFeature

@Suite("Hesap: baş harfler")
struct AccountInitialsTests {
    private static let turkish = Locale(identifier: "tr_TR")

    @Test(
        "İlk ve son kelimenin ilk harfi; tek kelimede tek harf; Türkçe büyük harf",
        arguments: [
            ("Mehmet Yılmaz", "MY"),
            ("ayşe nur kaya", "AK"),
            ("  Deniz  ", "D"),
            ("ilker ışık", "İI"),
            ("ırmak", "I"),
            ("", ""),
        ]
    )
    func initials(_ name: String, expected: String) {
        #expect(AccountInitials.initials(of: name, locale: Self.turkish) == expected)
    }

    @Test("İngilizcede i harfi noktasız büyür")
    func englishUppercase() {
        #expect(AccountInitials.initials(of: "ilker", locale: Locale(identifier: "en_US")) == "I")
    }
}

@Suite("Hesap: alan düzenleme")
struct AccountFieldEditorTests {
    @Test("Ad: değişmemiş ad kaydedilemez; 80'i aşan ad hata gösterir; boş ad yalnızca Kaydet'i kapatır")
    func name() {
        var editor = AccountFieldEditor(field: .name, initialValue: "Mehmet Yılmaz")
        #expect(!editor.canSave)

        editor.text = " Mehmet Yılmaz  "
        #expect(!editor.canSave, "Kırpılınca aynı")

        editor.text = String(repeating: "M", count: 81)
        #expect(editor.showsError)
        #expect(!editor.canSave)

        editor.text = "M"
        #expect(!editor.showsError)
        #expect(editor.canSave, "Sözleşmede en az 1 karakter")

        editor.text = "   "
        #expect(!editor.showsError)
        #expect(!editor.canSave)

        editor.text = "Ayşe Kaya "
        #expect(editor.canSave)
        #expect(editor.trimmed == "Ayşe Kaya")
    }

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

        await model.save(.name, value: "Ayşe Kaya")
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

        await model.save(.name, value: "Ayşe Kaya")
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

    init(fails: Bool = false) {
        self.fails = fails
    }

    func account() async throws -> UserAccount {
        if fails { throw Failure() }
        return current
    }

    func updateName(_ fullName: String) async throws -> UserAccount {
        if fails { throw Failure() }
        current = UserAccount(
            id: current.id, supportID: current.supportID, fullName: fullName, phoneNumber: current.phoneNumber,
            email: current.email, createdAt: current.createdAt)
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
