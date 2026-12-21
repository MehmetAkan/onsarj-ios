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
    @State private var dependencies = AppDependencies()
    /// Uygulamanın tek bildirim noktası; bildirimler açık sayfaların üstündeki pencerede çizilir.
    @State private var toastCenter = StatusToastCenter()
    @State private var toastWindow: StatusToastWindow?

    init() {
        MapLanguage.useAppLanguage()
    }

    var body: some Scene {
        WindowGroup {
            RootView(dependencies: dependencies)
                .environment(\.statusToastCenter, toastCenter)
                .task { await dependencies.startBackend() }
                .onAppear {
                    if toastWindow == nil { toastWindow = StatusToastWindow.install(center: toastCenter) }
                }
        }
    }
}
