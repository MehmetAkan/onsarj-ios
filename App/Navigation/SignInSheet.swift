import AuthFeature
import DesignSystem
import SwiftUI

/// Kayıt/giriş modalı (K-30): telefon → kod → (gerekirse) ad. Yalnızca Hedefler'in üstünde ("Plan" ve
/// `403 registration_required`) açılır; misafirin ana haritadaki aksiyonları küçük modalı açar (`GuestPromptView`).
/// Tam yükseklikte; telefon ve kod ekranında X vardır, misafir düğmesi yoktur. Ad adımında X yoktur ve modal aşağı
/// çekilerek kapanmaz (`SignInFlow`).
///
/// Modal `AuthGate.request`'e göre açılır; X ya da aşağı çekme vazgeçmedir, akışın tamamlanması başarı. Sonuç kapıya
/// bildirilir: Plan'dan açıldıysa plan kaldığı yerden başlar.
struct SignInSheet: View {
    let request: AuthGate.Request
    let dependencies: AppDependencies

    var body: some View {
        SignInFlow(
            entry: request.entry,
            showsReason: true,
            signIn: dependencies.backend.phoneSignIn,
            account: dependencies.accountRepository,
            formatter: dependencies.phoneNumberFormatter,
            consents: dependencies.consentServices,
            onClose: { finish(signedIn: false) },
            onFinished: { finish(signedIn: true) }
        )
        .onsarjDynamicTypeRange()
    }

    private func finish(signedIn: Bool) {
        let gate = dependencies.authGate
        Task { await gate.finish(signedIn: signedIn) }
    }
}

extension View {
    /// Kayıt/giriş modalını bu sayfanın (Hedefler) üstünde sunar.
    func signInModal(dependencies: AppDependencies) -> some View {
        let gate = dependencies.authGate
        return sheet(
            item: Binding(
                get: { gate.request },
                set: { request in
                    if request == nil { Task { await gate.finish(signedIn: false) } }
                }
            )
        ) { request in
            SignInSheet(request: request, dependencies: dependencies)
        }
    }
}
