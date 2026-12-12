import OnsarjDomain
import SwiftUI

/// Plan seçenekleri veya şarj ağları, başka bir özelliğin gezinme yığınında (ör. Ayarlar) — yığınsız giriş.
///
/// Kendi `NavigationStack`'ini kurmaz: ev sahibinin yığınına itilmiş bir sayfa olarak çizilir ve alt sayfalarını
/// (şarj ağları, ağ seçici) ev sahibinin yoluna (`path`) iter. Sayfalar `PlanOptionsView` ile aynıdır
/// (`RoutePreferencesFlow`); yalnızca yığının sahibi farklıdır. Kökteki geri oku ev sahibinin yolundan bu sayfayı
/// çıkarır; her sayfadaki X `onClose`'u çağırır (ev sahibi modalın tamamını kapatır). Yöntem: CLAUDE.md 5.3 notu.
public struct RoutePreferencesHostedFlow: View {
    /// Akışın ilk sayfası.
    public enum Entry: Sendable, Hashable {
        /// Plan seçenekleri; şarj ağları ondan açılır.
        case planOptions
        /// Doğrudan şarj ağları.
        case chargingNetworks
    }

    @State private var model: RoutePreferencesModel
    @Binding private var path: NavigationPath
    private let entry: Entry
    private let catalog: any ChargingNetworkCatalog
    private let onClose: () -> Void

    /// - Parameters:
    ///   - entry: İlk sayfa.
    ///   - preferencesStore: Tercihlerin deposu.
    ///   - networkCatalog: Şarj ağı kataloğu (ad çözümü ve arama).
    ///   - stationRepository: Kalıcı kaçınılan istasyonların adları.
    ///   - path: Ev sahibi yığının yolu; bu sayfa onun son öğesidir.
    ///   - onClose: X'e dokunuldu; ev sahibi modalı kapatmalı.
    public init(
        entry: Entry,
        preferencesStore: any RoutePreferencesStoring,
        networkCatalog: any ChargingNetworkCatalog,
        stationRepository: any StationRepository,
        path: Binding<NavigationPath>,
        onClose: @escaping () -> Void
    ) {
        _model = State(
            initialValue: RoutePreferencesModel(
                store: preferencesStore, catalog: networkCatalog, stationRepository: stationRepository))
        _path = path
        self.entry = entry
        catalog = networkCatalog
        self.onClose = onClose
    }

    public var body: some View {
        root
            .navigationDestination(for: RoutePreferencesFlow.Destination.self, destination: flow.destination)
            .task { await model.load() }
    }

    @ViewBuilder private var root: some View {
        switch entry {
        case .planOptions:
            flow.planOptions(onBack: pop)
        case .chargingNetworks:
            flow.networks(onBack: pop)
        }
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
