import SwiftUI

/// Misafirin küçük modalda seçtiği yol (K-30 ek notu). İkisi de aynı telefon/SMS akışına gider (backend tek akış);
/// yalnızca telefon sayfasının başlığı farklıdır.
public enum SignInIntent: Sendable, Hashable {
    /// "Giriş yap": var olan hesap.
    case signIn
    /// "Kaydol": yeni hesap.
    case signUp

    /// Telefon sayfasının başlığı.
    var phoneTitleKey: LocalizedStringKey {
        switch self {
        case .signIn: "signin.phone.navTitle"
        case .signUp: "signup.phone.navTitle"
        }
    }
}
