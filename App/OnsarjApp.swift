//
//  OnsarjApp.swift
//  Onsarj
//
//  Created by Mehmet Akan on 1.10.2026.
//

import DesignSystem
import MapEngine
import SwiftUI

@main
struct OnsarjApp: App {
    /// CarPlay sahnesini tanımlar (`AppDelegate`).
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var dependencies = AppDependencies.shared
    /// Uygulamanın tek bildirim noktası; bildirimler açık sayfaların üstündeki pencerede çizilir.
    @State private var toastCenter = StatusToastCenter()
    @State private var toastWindow: StatusToastWindow?
    /// Açılış efekti yalnızca uygulama sıfırdan açılırken oynar; arka plandan dönüşte durum korunduğu için oynamaz.
    @State private var launchReveal = LaunchRevealState(isPending: LaunchRevealWindow.shouldPlay)

    init() {
        MapLanguage.useAppLanguage()
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if CarPlayPreview.isRequested {
                CarPlayPreview(dependencies: dependencies)
                    .task { await dependencies.startBackend() }
            } else {
                mainContent
            }
            #else
            mainContent
            #endif
        }
    }

    /// Uygulamanın ana içeriği.
    private var mainContent: some View {
        RootView(dependencies: dependencies)
            .scaleEffect(launchReveal.isContentSettled ? 1 : LaunchRevealState.contentStartScale)
            .environment(\.statusToastCenter, toastCenter)
            .task { await dependencies.startBackend() }
            .onAppear {
                if toastWindow == nil { toastWindow = StatusToastWindow.install(center: toastCenter) }
                installLaunchReveal()
            }
    }

    /// Açılış efektini kurar. Efekt uygulamayı göstermeye başlayınca ana sayfa hafifçe yerine oturur; bitince
    /// pencere kaldırılır.
    private func installLaunchReveal() {
        guard launchReveal.isPending else { return }
        launchReveal.isPending = false
        launchReveal.window = LaunchRevealWindow.install(
            onReveal: { animation in
                withAnimation(animation) { launchReveal.isContentSettled = true }
            },
            onFinished: {
                launchReveal.window?.isHidden = true
                launchReveal.window = nil
            }
        )
        if launchReveal.window == nil { launchReveal.isContentSettled = true }
    }
}

/// Açılış efektinin uygulama tarafındaki durumu.
@Observable
@MainActor
private final class LaunchRevealState {
    /// Efekt başlarken ana sayfanın ölçeği; efekt onu 1'e indirir ("yerine oturma").
    static let contentStartScale: CGFloat = 1.04

    /// Efekt henüz kurulmadı ama bu açılışta oynayacak.
    var isPending: Bool
    var isContentSettled: Bool
    var window: LaunchRevealWindow?

    init(isPending: Bool) {
        self.isPending = isPending
        isContentSettled = !isPending
    }
}
