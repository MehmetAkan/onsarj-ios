import Foundation
import Observation
import OnsarjDomain

/// Profili düzenle sayfasının durumu: ad ve soyad alanları, kaydedilebilirlik ve kaydetme.
///
/// Alanlar hesaptaki ad ve soyaddan dolar; eski hesapta (ikisi ayrı kayıtlı değil) kayıtlı ad son kelimeden ayrılır
/// (`UserAccount.personName`). Bu tahmin sürücü bir alanı değiştirip kaydedene kadar sunucuya yazılmaz; kaydedince
/// iki alan da ekranda göründüğü haliyle gider. Doğrulama kayıttaki ad adımıyla aynıdır. "Kaydet" yalnızca ad geçerli
/// ve ekrana gelen halden farklıyken açıktır.
@MainActor
@Observable
final class EditProfileModel {
    private(set) var firstName: String
    private(set) var lastName: String
    /// Kaydetme sürüyor.
    private(set) var isSaving = false

    @ObservationIgnored private let savedName: PersonName?
    @ObservationIgnored private let account: AccountModel

    init(account: AccountModel) {
        self.account = account
        let name = account.account?.personName ?? PersonName(first: "", last: "")
        savedName = name.normalized
        firstName = name.first
        lastName = name.last
    }

    func updateFirstName(_ value: String) {
        firstName = String(value.prefix(PersonName.maxLength))
    }

    func updateLastName(_ value: String) {
        lastName = String(value.prefix(PersonName.maxLength))
    }

    /// Rozette gösterilen ad; alanlar yazıldıkça güncellenir.
    var displayName: String {
        "\(firstName) \(lastName)"
    }

    /// Birleşik ad sınırı aşıyor; kartın altında uyarı gösterilir.
    var isTooLong: Bool {
        name.isTooLong
    }

    var canSave: Bool {
        guard let normalized = name.normalized, !isSaving else { return false }
        return normalized != savedName
    }

    /// Ad ve soyadı kaydeder. Başarılıysa `true`; değilse hesap modeli uyarı gösterir.
    func save() async -> Bool {
        guard canSave else { return false }
        isSaving = true
        defer { isSaving = false }
        return await account.saveName(name)
    }

    private var name: PersonName {
        PersonName(first: firstName, last: lastName)
    }
}
