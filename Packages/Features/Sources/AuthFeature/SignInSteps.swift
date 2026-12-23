import PhoneNumbers
import SwiftUI

/// Telefon ve kod adımlarının görünümleri. Kendi yığınlı akış (`SignInFlow`) ve yığınsız giriş (`SignInHostedFlow`)
/// aynı görünümleri kullanır; yalnızca gezinme kabı farklıdır.
@MainActor
struct SignInSteps {
    let model: SignInFlowModel
    let formatter: PhoneNumberFormatter

    func phoneEntry(
        chrome: SignInStepChrome,
        titleKey: LocalizedStringKey = SignInIntent.signUp.phoneTitleKey,
        showsReason: Bool = false,
        onContinueAsGuest: (() -> Void)? = nil
    ) -> some View {
        PhoneEntryView(
            model: PhoneEntryModel(formatter: formatter, onSubmit: model.requestCode(for:)),
            chrome: chrome,
            titleKey: titleKey,
            showsReason: showsReason,
            onContinueAsGuest: onContinueAsGuest
        )
    }

    func verificationCode(chrome: SignInStepChrome) -> some View {
        let parsed = formatter.parse(model.phoneNumber ?? "", for: formatter.defaultCountry())
        return VerificationCodeView(
            model: VerificationCodeModel(
                phoneNumber: "\(parsed.country.displayDialCode) \(parsed.formatted)",
                resendInterval: TimeInterval(model.challenge?.resendAfter ?? 0),
                onSubmit: model.verify,
                onResend: model.resendCode
            ),
            chrome: chrome
        )
    }
}
