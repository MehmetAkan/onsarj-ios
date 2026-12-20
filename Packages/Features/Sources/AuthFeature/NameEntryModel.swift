import Foundation
import Observation
import OnsarjDomain

/// Ad ve soyad ekranının durumu: girilen iki alan, geçerlilikleri ve kaydetme.
///
/// Doğrulama ve birleştirme kuralları `PersonName`'dedir (Profili düzenle aynı kuralı kullanır). Doğrulama bilerek
/// gevşektir: karakter süzülmez, katı bir kural geçerli isimleri reddeder.
@MainActor
@Observable
final class NameEntryModel {
    /// Adı kaydeden kapanış; başarılıysa `true`.
    typealias SaveHandler = @MainActor (_ fullName: String) async -> Bool

    /// Birleşik adın en fazla uzunluğu. Tek alan da bunu aşamaz; fazlası alana girmez.
    static var maxLength: Int {
        PersonName.maxLength
    }

    /// Girilen ad, yazıldığı gibi; en fazla `maxLength` karakter.
    private(set) var firstName: String

    /// Girilen soyad, yazıldığı gibi; en fazla `maxLength` karakter.
    private(set) var lastName: String

    /// Kaydetme sürüyor.
    private(set) var isSaving = false

    /// Kaydetme başarısız; üstte kırmızı bildirim gösterilir. Her başarısızlıkta yeni kimlik, kapanınca `nil`.
    private(set) var saveFailure: UUID?

    /// Kayıttaki rıza (şartların kabulü); `nil` ise (önizlemeler, rıza kaynağı verilmemiş akış) not görünmez.
    let agreement: ConsentAgreementModel?

    @ObservationIgnored private let onSave: SaveHandler

    init(
        firstName: String = "",
        lastName: String = "",
        agreement: ConsentAgreementModel? = nil,
        onSave: @escaping SaveHandler
    ) {
        self.firstName = Self.limited(firstName)
        self.lastName = Self.limited(lastName)
        self.agreement = agreement
        self.onSave = onSave
    }

    func updateFirstName(_ value: String) {
        firstName = Self.limited(value)
    }

    func updateLastName(_ value: String) {
        lastName = Self.limited(value)
    }

    /// İki alan da geçerli ve birleşik ad sınır içindeyse backend'e gidecek ad; değilse `nil`.
    var fullName: String? {
        name.fullName
    }

    /// Birleşik ad sınırı aşıyor; alanın altında uyarı gösterilir.
    var isTooLong: Bool {
        name.isTooLong
    }

    var canContinue: Bool {
        fullName != nil && !isSaving
    }

    /// Önce şartların kabulünü, sonra adı kaydeder; biri başarısızsa hata bildirimi gösterilir ve ekranda kalınır.
    /// Rızalar önce yazılır: ad kaydedilince akış biter, rıza kaydı yarım kalmasın.
    func save() async {
        guard canContinue, let fullName else { return }
        isSaving = true
        defer { isSaving = false }
        if let agreement, await !agreement.record() {
            saveFailure = UUID()
            return
        }
        saveFailure = await onSave(fullName) ? nil : UUID()
    }

    func dismissSaveFailure() {
        saveFailure = nil
    }

    private static func limited(_ value: String) -> String {
        String(value.prefix(maxLength))
    }

    private var name: PersonName {
        PersonName(first: firstName, last: lastName)
    }
}
