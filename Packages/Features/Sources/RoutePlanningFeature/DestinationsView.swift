import CoreLocation
import DesignSystem
import Localization
import MapEngine
import OnsarjDomain
import SwiftUI

/// Hedefler modalının kökü: rota noktaları, haritadaki tahmini rota ve plan seçenekleri.
///
/// Uygulama katmanı bu görünümü haritanın üstünde sistem sayfası olarak sunar. Sayfa içerik yüksekliğinde açılır
/// ve arkadaki harita dokunmaya açık kalır. Sağ üstteki düğme plan seçeneklerini aynı modal içinde iter; o
/// sayfalarda modal tam yüksekliğe çıkar, Hedefler'e dönülünce yeniden içerik yüksekliğine iner. Plan seçenekleri
/// sayfalarındaki X, Hedefler'e döner (Hedefler'in kendisi geri okuyla kapanır).
///
/// Taslak uygulama katmanındadır (`draft` bağı): ekran listeyi sıralar, ters çevirir ve nokta kaldırır; yeni nokta
/// için aramayı kendisi açmaz, `onPick` ile bildirir (CLAUDE.md 5.3 kural 1). Taslak her değiştiğinde ön rota
/// beklemeyle yeniden istenir ve haritanın önizlemesi `onPreviewChange` ile bildirilir.
public struct DestinationsView: View {
    enum Destination: Hashable {
        case planOptions
        case networks
        case picker(NetworkPickerMode)
    }

    @Binding private var draft: RouteDraft
    @State private var model: DestinationsModel
    @State private var preferences: RoutePreferencesModel
    @State private var path: [Destination] = []
    @State private var fittedHeight: CGFloat?
    @State private var detent = PresentationDetent.medium
    private let catalog: any ChargingNetworkCatalog
    private let onBack: () -> Void
    private let onPick: (RoutePickTarget) -> Void
    private let onPlan: (RouteDraft) -> Void
    private let onPreviewChange: (MapRoutePreview?) -> Void

    /// - Parameters:
    ///   - draft: Rota taslağı.
    ///   - estimator: Ön rotanın kaynağı.
    ///   - locationUpdates: Kullanıcının konum akışı; "Benim konumum" bununla çözülür.
    ///   - preferencesStore: Plan seçeneklerinin deposu.
    ///   - networkCatalog: Şarj ağı kataloğu.
    ///   - onBack: Geri okuna dokunuldu; Hedefler kapanmalı ve taslak bırakılmalı.
    ///   - onPick: Yeni bir nokta istendi ("Durak ekle" veya bir satıra dokunuldu).
    ///   - onPlan: "Plan"a dokunuldu.
    ///   - onPreviewChange: Haritada önizlenecek rota değişti.
    public init(
        draft: Binding<RouteDraft>,
        estimator: any RouteEstimating,
        locationUpdates: @escaping @MainActor () -> AsyncStream<CLLocation>,
        preferencesStore: any RoutePreferencesStoring,
        networkCatalog: any ChargingNetworkCatalog,
        onBack: @escaping () -> Void,
        onPick: @escaping (RoutePickTarget) -> Void,
        onPlan: @escaping (RouteDraft) -> Void,
        onPreviewChange: @escaping (MapRoutePreview?) -> Void
    ) {
        self.init(
            draft: draft,
            model: DestinationsModel(
                estimator: estimator,
                locationUpdates: locationUpdates,
                estimateLabel: String(localized: "routePlanning.estimateLabel", bundle: .onsarj)
            ),
            preferences: RoutePreferencesModel(store: preferencesStore, catalog: networkCatalog),
            catalog: networkCatalog,
            onBack: onBack,
            onPick: onPick,
            onPlan: onPlan,
            onPreviewChange: onPreviewChange
        )
    }

    init(
        draft: Binding<RouteDraft>,
        model: DestinationsModel,
        preferences: RoutePreferencesModel,
        catalog: any ChargingNetworkCatalog,
        onBack: @escaping () -> Void = {},
        onPick: @escaping (RoutePickTarget) -> Void = { _ in },
        onPlan: @escaping (RouteDraft) -> Void = { _ in },
        onPreviewChange: @escaping (MapRoutePreview?) -> Void = { _ in }
    ) {
        _draft = draft
        _model = State(initialValue: model)
        _preferences = State(initialValue: preferences)
        self.catalog = catalog
        self.onBack = onBack
        self.onPick = onPick
        self.onPlan = onPlan
        self.onPreviewChange = onPreviewChange
    }

    public var body: some View {
        NavigationStack(path: $path) {
            DestinationsPage(
                draft: $draft,
                model: model,
                onBack: onBack,
                onPlanOptions: { path.append(.planOptions) },
                onPick: onPick,
                onPlan: onPlan,
                onIdealHeightChange: { fittedHeight = $0 }
            )
            .navigationDestination(for: Destination.self, destination: destination)
        }
        .presentationDetents([fittedDetent, .large], selection: $detent)
        .presentationBackgroundInteraction(.enabled(upThrough: fittedDetent))
        .onChange(of: path) { updateDetent() }
        .onChange(of: fittedHeight) { updateDetent() }
        .onChange(of: draft, initial: true) { _, draft in model.draftDidChange(draft) }
        .onChange(of: model.preview, initial: true) { _, preview in onPreviewChange(preview) }
        .task { await model.observeLocation() }
        .task { await preferences.load() }
    }

    @ViewBuilder
    private func destination(_ destination: Destination) -> some View {
        switch destination {
        case .planOptions:
            PlanOptionsPage(
                model: preferences,
                onEditNetworks: { path.append(.networks) },
                onBack: pop,
                onClose: popToRoot
            )
        case .networks:
            ChargingNetworksView(
                model: preferences,
                onAdd: { path.append(.picker($0)) },
                onBack: pop,
                onClose: popToRoot
            )
        case .picker(let mode):
            NetworkPickerView(
                model: NetworkPickerModel(mode: mode, preferences: preferences, catalog: catalog),
                onBack: pop,
                onClose: popToRoot
            )
        }
    }

    /// Hedefler'de içerik yüksekliği, plan seçeneklerinde tam yükseklik.
    private var fittedDetent: PresentationDetent {
        fittedHeight.map { .height($0) } ?? .medium
    }

    private func updateDetent() {
        detent = path.isEmpty ? fittedDetent : .large
    }

    private func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    private func popToRoot() {
        path.removeAll()
    }
}
