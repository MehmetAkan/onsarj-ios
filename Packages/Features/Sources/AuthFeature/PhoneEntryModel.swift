import Localization
import Observation
import OnsarjDomain
import PhoneNumbers

/// Telefon numarası giriş ekranının durumu: seçili ülke, çözümlenmiş numara ve kod isteğinin sonucu.
///
/// Numara kuralları (biçim, uzunluk, geçerlilik) `PhoneNumberFormatter`'dan gelir;
/// model elle kural yazmaz.
@MainActor
@Observable
final class PhoneEntryModel {
    /// Kod isteğini yapan kapanış; numara E.164.
    typealias SubmitHandler = @MainActor (_ phoneNumber: String) async throws(PhoneSignInError) -> Void

    @ObservationIgnored let formatter: PhoneNumberFormatter

    /// Girilen numara. Ülke de bunun içindedir: `+` ile başlayan bir numara
    /// yapıştırıldığında ülke numaradan belirlenir. Değiştirmek için `updateNumber(_:)`.
    private(set) var number: ParsedPhoneNumber

    var isCountryPickerPresented = false

    /// Son isteğin hatası; numara değişince temizlenir.
    private(set) var error: PhoneSignInError?

    /// Ekranın üstündeki kırmızı bildirim: alan hatası dışındaki hatalar. Her başarısızlıkta yenidir, kapanınca `nil`.
    private(set) var failure: SignInFailure?

    /// Süren istek. Varken ikinci istek başlatılmaz.
    private(set) var submission: Task<Void, Never>?

    @ObservationIgnored private let onSubmit: SubmitHandler

    /// - Parameters:
    ///   - country: Başlangıç ülkesi; verilmezse cihazın bölgesinden alınır.
    ///   - input: Başlangıç numarası.
    ///   - onSubmit: Kod isteğini yapan kapanış.
    init(
        formatter: PhoneNumberFormatter,
        country: PhoneCountry? = nil,
        input: String = "",
        onSubmit: @escaping SubmitHandler
    ) {
        self.formatter = formatter
        number = formatter.parse(input, for: country ?? formatter.defaultCountry())
        self.onSubmit = onSubmit
    }

    /// Alan hatası: numara reddedildi; alanın altında gösterilir. Diğer hatalar üstte bildirimdir (`failure`).
    var fieldError: PhoneSignInError? {
        error == .invalidPhoneNumber ? error : nil
    }

    func dismissFailure() {
        failure = nil
    }

    /// "Devam": numara geçerli ve istek sürmüyor.
    var canSubmit: Bool {
        number.isValid && submission == nil
    }

    func updateNumber(_ number: ParsedPhoneNumber) {
        guard number != self.number else { return }
        self.number = number
        error = nil
    }

    /// Kod ister. Numara geçersizse ya da istek sürüyorsa bir şey yapmaz.
    func submit() {
        guard canSubmit, let e164 = number.e164 else { return }
        error = nil
        submission = Task {
            defer { submission = nil }
            do throws(PhoneSignInError) {
                try await onSubmit(e164)
            } catch {
                self.error = error
                if error != .invalidPhoneNumber {
                    failure = SignInFailure(error: error)
                }
            }
        }
    }

    var country: PhoneCountry {
        number.country
    }

    /// Alanın yer tutucusu: seçili ülkenin örnek numarası, yoksa genel metin.
    var placeholder: String {
        formatter.exampleNumber(for: country) ?? String(localized: "signup.phone.placeholder", bundle: .onsarj)
    }

    /// Ülke değişince girilen rakamlar yeni ülkenin biçimine göre yeniden biçimlenir.
    func select(_ country: PhoneCountry) {
        updateNumber(formatter.parse(number.nationalDigits, for: country))
    }
}
