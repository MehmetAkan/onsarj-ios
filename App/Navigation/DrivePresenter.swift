import DesignSystem
import Localization
import NavigationEngine
import NavigationFeature
import ProfileFeature
import SearchFeature
import SwiftUI

/// Navigasyon ekranının tam ekran sunumu ve açılışta yarım kalan yolculuğun sorusu (`DriveCoordinator`).
///
/// Navigasyonun alt menüsündeki sayfaları başka özelliklerden burada verir ve sesli yönlendirme tercihini
/// (`VoiceGuidancePreference`) uygulamanın tek navigasyon oturumuna anında uygular.
private struct DrivePresenter: ViewModifier {
    @Bindable var coordinator: DriveCoordinator
    let dependencies: AppDependencies
    /// Yarım kalan yolculuk aranabilir mi: kayıtlı kullanıcı ana haritada.
    let canResume: Bool

    @AppStorage(VoiceGuidancePreference.enabledStorageKey) private var storedVoiceEnabled = true
    @AppStorage(VoiceGuidancePreference.volumeStorageKey) private var storedVolume =
        VoiceGuidancePreference.Volume.high.rawValue

    func body(content: Content) -> some View {
        content
            .onChange(of: voiceGuidance, initial: true) { _, preference in
                dependencies.navigationSession.setVoice(
                    isMuted: !preference.isEnabled, volume: preference.volume.level)
            }
            .task(id: canResume) {
                guard canResume else { return }
                await coordinator.findResumable(dependencies: dependencies)
            }
            .alert(
                Text("navigation.resume.title", bundle: .onsarj), isPresented: isResumePromptPresented,
                presenting: coordinator.resumable
            ) { resumable in
                Button {
                    coordinator.resume(resumable, dependencies: dependencies)
                } label: {
                    Text("navigation.resume.continue", bundle: .onsarj)
                }
                Button(role: .destructive) {
                    Task { await coordinator.end(resumable, dependencies: dependencies) }
                } label: {
                    Text("navigation.resume.end", bundle: .onsarj)
                }
            } message: { resumable in
                resumeMessage(resumable)
            }
            .fullScreenCover(isPresented: isScreenPresented, content: screen)
    }

    @ViewBuilder
    private func screen() -> some View {
        if let model = coordinator.screen {
            NavigationScreen(model: model, menuItems: NavigationMenuItem.allCases) { item, context in
                menuPage(item, context: context)
            }
            .onsarjDynamicTypeRange()
        }
    }

    private var voiceGuidance: VoiceGuidancePreference {
        VoiceGuidancePreference(storedEnabled: storedVoiceEnabled, storedVolume: storedVolume)
    }

    @ViewBuilder
    private func menuPage(_ item: NavigationMenuItem, context: NavigationMenuContext) -> some View {
        switch item {
        case .search:
            // Seçilen yer navigasyonun yer kartında açılır; "Ara" ile sonuç listesi ana sayfadaki gibi yok.
            SearchView(
                sources: dependencies.searchSources(),
                onClose: context.dismiss,
                onSubmit: { _ in },
                onSelect: context.showPlace
            )
            .presentationDragIndicator(.visible)
            .onsarjDynamicTypeRange()
        case .charging:
            context.chargeStopsPage
                .presentationDragIndicator(.visible)
                .onsarjDynamicTypeRange()
        case .saved:
            DriveSavedPlacesSheet(dependencies: dependencies, context: context)
        case .settings:
            NavigationSettingsView(onClose: context.dismiss)
                .presentationDragIndicator(.visible)
                .onsarjDynamicTypeRange()
        }
    }

    private func resumeMessage(_ resumable: ResumableJourney) -> Text {
        if let name = resumable.destinationName {
            Text("navigation.resume.message \(name)", bundle: .onsarj)
        } else {
            Text("navigation.resume.messageUnnamed", bundle: .onsarj)
        }
    }

    /// Sistem soruya bir "Vazgeç" düğmesi ekler; o seçilirse karar ertelenir (`postponeResumable`).
    private var isResumePromptPresented: Binding<Bool> {
        Binding(
            get: { coordinator.resumable != nil && coordinator.screen == nil },
            set: { isPresented in
                if !isPresented { coordinator.postponeResumable() }
            }
        )
    }

    /// Ekran yalnızca kendi düğmeleriyle kapanır (tam ekran, aşağı çekme yok).
    private var isScreenPresented: Binding<Bool> {
        Binding(
            get: { coordinator.screen != nil },
            set: { isPresented in
                if !isPresented { coordinator.screen = nil }
            }
        )
    }
}

extension View {
    /// Navigasyon ekranını tam ekran sunar; `canResume` iken açılışta yarım kalan yolculuğu sorar.
    func driving(_ coordinator: DriveCoordinator, dependencies: AppDependencies, canResume: Bool) -> some View {
        modifier(DrivePresenter(coordinator: coordinator, dependencies: dependencies, canResume: canResume))
    }
}
