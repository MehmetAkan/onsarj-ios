import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Plan seçenekleri modalının kökü: plan seçenekleri, şarj ağları ve ağ seçici aynı modal içinde
/// yığın geçişiyle açılır. Uygulama katmanı bu görünümü sunar; ana sayfa onu bilmez (CLAUDE.md 5.3).
///
/// Kaydet düğmesi yoktur: her değişiklik hemen saklanır. Her sayfadaki X ve aşağı çekme modalı kapatır;
/// hiçbir şey kaybolmaz. Üç sayfa aynı `RoutePreferencesModel`'i paylaşır.
public struct PlanOptionsView: View {
    @State private var model: RoutePreferencesModel
    @State private var path: [RoutePreferencesFlow.Destination] = []
    private let catalog: any ChargingNetworkCatalog
    private let onClose: () -> Void

    /// - Parameters:
    ///   - preferencesStore: Tercihlerin deposu.
    ///   - networkCatalog: Şarj ağı kataloğu (ad çözümü ve arama).
    ///   - stationRepository: Kalıcı kaçınılan istasyonların adları.
    ///   - onClose: X'e dokunuldu; modal kapatılmalı.
    public init(
        preferencesStore: any RoutePreferencesStoring,
        networkCatalog: any ChargingNetworkCatalog,
        stationRepository: any StationRepository,
        onClose: @escaping () -> Void
    ) {
        _model = State(
            initialValue: RoutePreferencesModel(
                store: preferencesStore, catalog: networkCatalog, stationRepository: stationRepository))
        catalog = networkCatalog
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack(path: $path) {
            flow.planOptions(onBack: nil)
                .navigationDestination(for: RoutePreferencesFlow.Destination.self, destination: flow.destination)
        }
        .task { await model.load() }
    }

    private var flow: RoutePreferencesFlow {
        RoutePreferencesFlow(
            model: model,
            catalog: catalog,
            push: { path.append($0) },
            pop: pop,
            onClose: onClose
        )
    }

    private func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }
}
