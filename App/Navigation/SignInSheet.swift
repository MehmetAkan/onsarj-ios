import AuthFeature
import DesignSystem
import Localization
import SwiftUI

/// Kayıt/giriş modalı (K-30): telefon → kod → (gerekirse) ad. Tam yükseklikte; telefon ve kod ekranında X vardır,
/// misafir düğmesi yoktur. Ad adımında X yoktur ve modal aşağı çekilerek kapanmaz (`SignInFlow`).
///
/// Modal `AuthGate.request`'e göre açılır; X ya da aşağı çekme vazgeçmedir, akışın tamamlanması başarı. Sonuç kapıya
/// bildirilir: Plan'dan açıldıysa plan kaldığı yerden başlar.
struct SignInSheet: View {
    let request: AuthGate.Request
    let dependencies: AppDependencies

    var body: some View {
        SignInFlow(
            entry: request.entry,
            showsReason: request.showsReason,
            signIn: dependencies.backend.phoneSignIn,
            account: dependencies.accountRepository,
            formatter: dependencies.phoneNumberFormatter,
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
    /// Kayıt/giriş modalını bu sayfanın üstünde sunar; modal yalnızca `router.signInHost == host` iken açılır (aynı
    /// anda tek sayfa sunulabilir).
    func signInModal(host: AppRouter.SignInHost, router: AppRouter, dependencies: AppDependencies) -> some View {
        let gate = dependencies.authGate
        return sheet(
            item: Binding(
                get: { router.signInHost == host ? gate.request : nil },
                set: { request in
                    if request == nil { Task { await gate.finish(signedIn: false) } }
                }
            )
        ) { request in
            SignInSheet(request: request, dependencies: dependencies)
        }
    }

    /// Kayıtlı oturum istem dışı bittiğinde ekranın altında kısa şerit: "Oturumun sona erdi, yeniden giriş yap".
    func sessionEndedNotice(_ id: UUID?, onDismiss: @escaping () -> Void) -> some View {
        overlay(alignment: .bottom) {
            if let id {
                NoticeBanner(
                    message: String(localized: "session.ended", bundle: .onsarj), id: id,
                    closeLabel: Text("common.close", bundle: .onsarj), onDismiss: onDismiss
                )
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.bottom, Spacing.lg)
            }
        }
    }
}
