import Foundation
import Observation
import OnsarjDomain

/// Profili düzenle sayfasının durumu: ad ve soyad alanları, kaydedilebilirlik ve kaydetme.
///
/// Alanlar kayıtlı adın ayrılmasıyla dolar (`PersonName(fullName:)`); birleştirme ve doğrulama kayıttaki ad adımıyla
/// aynıdır. "Kaydet" yalnızca ad geçerli ve kayıtlı addan farklıyken açıktır.
@MainActor
@Observable
final class EditProfileModel {
    private(set) var firstName: String
    private(set) var lastName: String
    /// Kaydetme sürüyor.
    private(set) var isSaving = false

    @ObservationIgnored private let savedFullName: String?
    @ObservationIgnored private let account: AccountModel

    init(account: AccountModel) {
        self.account = account
        savedFullName = account.account?.fullName
        let name = PersonName(fullName: savedFullName)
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
        guard let fullName = name.fullName, !isSaving else { return false }
        return fullName != savedFullName
    }

    /// Adı kaydeder. Başarılıysa `true`; değilse hesap modeli uyarı gösterir.
    func save() async -> Bool {
        guard canSave, let fullName = name.fullName else { return false }
        isSaving = true
        defer { isSaving = false }
        return await account.save(.name, value: fullName)
    }

    private var name: PersonName {
        PersonName(first: firstName, last: lastName)
    }
}
