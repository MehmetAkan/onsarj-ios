import DesignSystem
import Foundation
import HomeMapFeature
import SwiftUI

/// İzin açıklama ekranının sunumu (CLAUDE.md bölüm 7): ana harita ilk açıldığında sorulmamış izin (konum, bildirim)
/// varsa ekran tam ekran açılır; "Devam" sistem pencerelerini sırayla açar.
///
/// Ekran açılıştaki diğer işler bittikten sonra gelir: karşılama ve giriş akışı (`flow == .home`), "Şartlar
/// güncellendi" denetimi ve kayıtlı kullanıcıda yarım kalan yolculuk araması. Açık bir sayfa ya da soru varken
/// beklenir. Her kurulumda en fazla bir kez gösterilir: ekran bitince ya da sorulacak izin kalmadıysa bir daha
/// denenmez. Misafire de gösterilir.
private struct PermissionPrimerPresenter: ViewModifier {
    let dependencies: AppDependencies
    let router: AppRouter
    /// Açılıştaki denetimler bitti mi (şartlar, yarım kalan yolculuk).
    let isLaunchSettled: Bool

    @AppStorage(PermissionPrimerPresenter.shownStorageKey) private var wasShown = false
    @State private var items: [PermissionPrimerItem] = []

    func body(content: Content) -> some View {
        content
            .task(id: isReady) { await check() }
            .fullScreenCover(isPresented: isPresented) {
                PermissionPrimerView(
                    items: items,
                    locationSource: dependencies.locationSource,
                    notificationPermission: dependencies.notificationPermission,
                    onFinished: finish
                )
                .onsarjDynamicTypeRange()
            }
    }

    /// Ekran şimdi denenebilir mi.
    private var isReady: Bool {
        Self.isEnabled && (Self.isForced || !wasShown) && isLaunchSettled && router.isHomeIdle
            && dependencies.drive.resumable == nil && dependencies.drive.screen == nil
    }

    private var isPresented: Binding<Bool> {
        Binding(
            get: { !items.isEmpty },
            set: { isPresented in
                if !isPresented { items = [] }
            }
        )
    }

    @MainActor
    private func check() async {
        guard isReady, items.isEmpty else { return }
        // Oturum hazırlanmadan erişim (misafir/kayıtlı) kesin değildir; değişirse denetim yeniden çalışır.
        await dependencies.startBackend()
        guard isReady else { return }
        let pending = await PermissionPrimerItem.pending(
            locationSource: dependencies.locationSource,
            notificationPermission: dependencies.notificationPermission)
        guard isReady else { return }
        if pending.isEmpty {
            wasShown = true
        } else {
            items = pending
        }
    }

    private func finish() {
        wasShown = true
        items = []
    }

    /// Ekranın gösterildiğinin cihazdaki kaydı.
    static let shownStorageKey = "permissionPrimerShown"

    /// Ekran bu açılışta gösterilebilir mi. UI testleri (`-onsarjBackend fixture`) ekranı yalnızca
    /// `-onsarjPermissionPrimer YES` ile görür; böylece diğer testler sistem pencerelerine takılmaz.
    private static var isEnabled: Bool {
        #if DEBUG
        if BackendDependencies.isFixtureRequested {
            return isForced
        }
        #endif
        return true
    }

    /// UI testi ekranı istedi: daha önce gösterilmiş olsa da yeniden denenir (simülatörün kaydına dokunulmaz).
    private static var isForced: Bool {
        #if DEBUG
        BackendDependencies.isFixtureRequested && UserDefaults.standard.bool(forKey: "onsarjPermissionPrimer")
        #else
        false
        #endif
    }
}

extension AppRouter {
    /// Ana harita boşta mı: açılış akışı bitti, hiçbir sayfa, modal ya da onay açık değil.
    fileprivate var isHomeIdle: Bool {
        flow == .home && registrationPrompt == .guestPrompt && !isSavedItemsPresented && consentUpdate == nil
    }
}

extension View {
    /// Ana harita ilk açıldığında sorulmamış izinler için açıklama ekranını sunar.
    func permissionPrimer(dependencies: AppDependencies, router: AppRouter, isLaunchSettled: Bool) -> some View {
        modifier(
            PermissionPrimerPresenter(dependencies: dependencies, router: router, isLaunchSettled: isLaunchSettled))
    }
}
