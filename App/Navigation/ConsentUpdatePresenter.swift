import AuthFeature
import DesignSystem
import OnsarjDomain
import SwiftUI

/// "Şartlar güncellendi" onayı (API-7d): kayıtlı kullanıcı ana haritadayken güncel şartları ve aydınlatma metnini
/// kabul etmemişse onay tam ekran açılır ve kapatılamaz; kullanıcı kabul eder ya da çıkış yapar.
///
/// Denetim oturum ya da akış değişince (açılış, kayıt/giriş sonrası) çalışır. Kayıtlar okunamazsa (bağlantı yok) bir
/// şey gösterilmez; sonraki açılışta yeniden denenir. Yeni kullanıcı onayı kayıttaki ad adımında verdiği için bu ekranı
/// görmez.
private struct ConsentUpdatePresenter: ViewModifier {
    let dependencies: AppDependencies
    @Bindable var router: AppRouter
    let onSignedOut: () -> Void
    /// Denetim, verilen erişim için bitti (onay gerekse de gerekmese de); izin açıklama ekranı bunu bekler. Yarıda
    /// kalan (yeni denetimle değiştirilen) denetimde çağrılmaz.
    let onChecked: (AccountAccess) -> Void

    /// Denetimi yeniden çalıştıran durum.
    private struct Trigger: Equatable {
        let access: AccountAccess
        let flow: AppRouter.Flow
    }

    func body(content: Content) -> some View {
        content
            .task(id: Trigger(access: dependencies.authGate.access, flow: router.flow)) { await check() }
            .fullScreenCover(item: $router.consentUpdate) { update in
                ConsentUpdateView(
                    documents: update.documents,
                    repository: dependencies.consentRepository,
                    onAccepted: { router.consentUpdate = nil },
                    onSignOut: signOut
                )
                .onsarjDynamicTypeRange()
            }
    }

    @MainActor
    private func check() async {
        let access = dependencies.authGate.access
        defer { if !Task.isCancelled { onChecked(access) } }
        guard dependencies.authGate.access == .registered, router.flow == .home, router.consentUpdate == nil
        else { return }
        let pending = await dependencies.consentServices.pendingDocuments()
        guard !pending.isEmpty else { return }
        router.consentUpdate = ConsentUpdate(documents: pending)
    }

    /// Kabul etmeden çıkış: oturum kapanır, karşılamaya dönülür (`AppRouter.didSignOut` onayı da kapatır).
    @MainActor
    private func signOut() async -> Bool {
        do {
            try await dependencies.accountRepository.signOut()
        } catch {
            return false
        }
        onSignedOut()
        return true
    }
}

extension View {
    /// Kayıtlı kullanıcıya gerektiğinde "Şartlar güncellendi" onayını sunar.
    /// Denetim her bitişte, denetlenen erişimle `onChecked` çağrılır.
    func consentUpdates(
        dependencies: AppDependencies,
        router: AppRouter,
        onSignedOut: @escaping () -> Void,
        onChecked: @escaping (AccountAccess) -> Void
    ) -> some View {
        modifier(
            ConsentUpdatePresenter(
                dependencies: dependencies, router: router, onSignedOut: onSignedOut, onChecked: onChecked))
    }
}
