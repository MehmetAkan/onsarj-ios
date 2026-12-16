import DesignSystem
import Foundation
import Localization
import OnsarjDomain
import SwiftUI

/// Kayıt/giriş adımlarında sayfanın üstünde kırmızı bildirimle (`StatusToast`) gösterilen hata. Her başarısızlığın
/// kimliği yenidir; aynı hata art arda da gösterilir.
struct SignInFailure: Equatable, Identifiable {
    let id = UUID()
    let error: PhoneSignInError
}

extension SignInStepChrome {
    /// Bildirimin yeri: adımın üst çubuğuna göre (`SignInHeader`).
    var toastPlacement: StatusToastPlacement {
        onClose == nil
            ? .screenHeader(backButton: onBack != nil)
            : .modalHeader(leadingButton: onBack != nil)
    }
}

extension View {
    /// Varsa hatayı adımın üstünde, geri okunun yanında kırmızı bildirimle gösterir.
    func signInFailureToast(
        _ failure: SignInFailure?, chrome: SignInStepChrome, onDismiss: @escaping () -> Void
    ) -> some View {
        statusToast(
            failure.map { StatusToast(.error, message: $0.error.message, id: $0.id) },
            placement: chrome.toastPlacement,
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: onDismiss
        )
    }
}
