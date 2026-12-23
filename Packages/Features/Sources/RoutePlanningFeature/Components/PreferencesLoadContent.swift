import DesignSystem
import Localization
import SwiftUI

/// Tercih sayfalarının içeriği okumaya göre: okunurken ilerleme göstergesi, okunamadıysa "Tercihler yüklenemedi" ve
/// "Tekrar dene", okunduysa içerik. Okunmadan içerik gösterilmez: değişiklik backend'deki kaydı ezerdi.
struct PreferencesLoadContent<Content: View>: View {
    let model: RoutePreferencesModel
    @ViewBuilder let content: () -> Content

    var body: some View {
        switch model.loadState {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.xl)
        case .failed:
            RetryMessage(
                Text("routePreferences.loadFailed", bundle: .onsarj),
                retryTitle: Text("common.retry", bundle: .onsarj)
            ) {
                Task { await model.load() }
            }
            .padding(.horizontal, Spacing.screenMargin)
            .padding(.top, Spacing.xl)
        case .loaded:
            content()
        }
    }
}
