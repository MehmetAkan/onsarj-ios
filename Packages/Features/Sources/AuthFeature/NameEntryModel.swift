import Foundation
import Observation
import OnsarjDomain

/// Ad ve soyad ekranının durumu: girilen iki alan, geçerlilikleri ve kaydetme.
///
/// Doğrulama bilerek gevşektir. Karakter süzülmez: isimlerde kesme işareti, tire ve boşluk bulunabilir; katı bir kural
/// geçerli isimleri reddeder. Kurallar: her alan kırpıldıktan sonra en az bir karakter ve en az bir harf içerir;
/// backend'e tek `full_name` gider ("Ad Soyad", tek boşlukla birleşik, kırpılmış) ve bu
/// `UserAccount.nameLengthRange` sınırını (80) aşamaz. Android aynı kuralı uygular (`Docs/Backend/api-inceleme.md`).
@MainActor
@Observable
final class NameEntryModel {
    /// Adı kaydeden kapanış; başarılıysa `true`.
    typealias SaveHandler = @MainActor (_ fullName: String) async -> Bool

    /// Birleşik adın en fazla uzunluğu. Tek alan da bunu aşamaz; fazlası alana girmez.
    static var maxLength: Int {
        UserAccount.nameLengthRange.upperBound
    }

    /// Girilen ad, yazıldığı gibi; en fazla `maxLength` karakter.
    private(set) var firstName: String

    /// Girilen soyad, yazıldığı gibi; en fazla `maxLength` karakter.
    private(set) var lastName: String

    /// Kaydetme sürüyor.
    private(set) var isSaving = false

    /// Kaydetme başarısız; üstte kırmızı bildirim gösterilir. Her başarısızlıkta yeni kimlik, kapanınca `nil`.
    private(set) var saveFailure: UUID?

    @ObservationIgnored private let onSave: SaveHandler

    init(firstName: String = "", lastName: String = "", onSave: @escaping SaveHandler) {
        self.firstName = Self.limited(firstName)
        self.lastName = Self.limited(lastName)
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
        let first = Self.trimmed(firstName)
        let last = Self.trimmed(lastName)
        guard Self.isValid(first), Self.isValid(last), !isTooLong else { return nil }
        return "\(first) \(last)"
    }

    /// Birleşik ad sınırı aşıyor; alanın altında uyarı gösterilir.
    var isTooLong: Bool {
        "\(Self.trimmed(firstName)) \(Self.trimmed(lastName))".count > Self.maxLength
    }

    var canContinue: Bool {
        fullName != nil && !isSaving
    }

    /// Adı kaydeder; başarısızsa hata bildirimi gösterilir.
    func save() async {
        guard canContinue, let fullName else { return }
        isSaving = true
        defer { isSaving = false }
        saveFailure = await onSave(fullName) ? nil : UUID()
    }

    func dismissSaveFailure() {
        saveFailure = nil
    }

    private static func limited(_ value: String) -> String {
        String(value.prefix(maxLength))
    }

    private static func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Kırpılmış değer en az bir karakterdir ve en az bir harf içerir.
    private static func isValid(_ trimmed: String) -> Bool {
        trimmed.contains(where: \.isLetter)
    }
}
