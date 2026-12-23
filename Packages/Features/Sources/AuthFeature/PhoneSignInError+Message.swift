import Foundation
import Localization
import OnsarjDomain

extension PhoneSignInError {
    /// Kullanıcıya gösterilen mesaj: ne olduğunu ve ne yapılabileceğini söyler (CLAUDE.md 6.3).
    var message: String {
        switch self {
        case .invalidPhoneNumber:
            String(localized: "signup.phone.error.invalid", bundle: .onsarj)
        case .invalidCode:
            String(localized: "verification.error.invalidCode", bundle: .onsarj)
        case .rateLimited(let seconds?):
            String.localizedStringWithFormat(
                String(localized: "signup.error.rateLimited", bundle: .onsarj), seconds)
        case .rateLimited(nil):
            String(localized: "signup.error.rateLimited.later", bundle: .onsarj)
        case .smsUnavailable:
            String(localized: "signup.error.smsUnavailable", bundle: .onsarj)
        case .offline:
            String(localized: "signup.error.offline", bundle: .onsarj)
        case .unavailable:
            String(localized: "signup.error.unavailable", bundle: .onsarj)
        }
    }
}
