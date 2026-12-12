import OnsarjDomain
import SwiftUI

/// Araç ayarları veya "Araç ekle", başka bir özelliğin gezinme yığınında (ör. Ayarlar) — yığınsız giriş.
///
/// Kendi `NavigationStack`'ini kurmaz: ev sahibinin yığınına itilmiş bir sayfa olarak çizilir ve alt sayfalarını
/// ev sahibinin yoluna (`path`) iter. Sayfalar ana sayfadan açılan modallarla (`VehicleSettingsView`,
/// `GarageView`) aynıdır (`VehicleSettingsFlow`, `AddVehicleFlow`); yalnızca yığının sahibi farklıdır. Kökteki geri
/// oku ev sahibinin yolundan bu sayfayı çıkarır. Her sayfadaki X `onClose`'u çağırır (ev sahibi modalın tamamını
/// kapatır). Araç silinince veya eklenince modal kapanmaz: `onVehiclesChanged` çağrılır, ev sahibi kendi listesine
/// döner ve araç bilgisini yeniler. Yöntem: CLAUDE.md 5.3 notu.
public struct GarageHostedFlow: View {
    /// Akışın ilk sayfası.
    public enum Entry: Sendable, Hashable {
        /// Aracın ayarları.
        case vehicleSettings(Vehicle.ID)
        /// "Araç ekle": markalar.
        case addVehicle
    }

    private let entry: Entry
    private let repository: any VehicleRepository
    private let catalog: any VehicleCatalog
    private let limits: GarageLimits
    @Binding private var path: NavigationPath
    private let onVehiclesChanged: () -> Void
    private let onClose: () -> Void

    /// - Parameters:
    ///   - entry: İlk sayfa.
    ///   - repository: Araç deposu.
    ///   - catalog: Araç kataloğu ("Araç ekle" için).
    ///   - appConfig: Açılış yapılandırması; garaj ve profil sınırları buradan okunur.
    ///   - path: Ev sahibi yığının yolu; bu sayfa onun son öğesidir.
    ///   - onVehiclesChanged: Araç silindi veya eklendi; ev sahibi kendi listesine dönmeli ve araç bilgisini
    ///     yenilemeli.
    ///   - onClose: X'e dokunuldu; ev sahibi modalı kapatmalı.
    public init(
        entry: Entry,
        repository: any VehicleRepository,
        catalog: any VehicleCatalog,
        appConfig: any AppConfigProviding,
        path: Binding<NavigationPath>,
        onVehiclesChanged: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.entry = entry
        self.repository = repository
        self.catalog = catalog
        limits = GarageLimits(config: appConfig)
        _path = path
        self.onVehiclesChanged = onVehiclesChanged
        self.onClose = onClose
    }

    public var body: some View {
        switch entry {
        case .vehicleSettings(let vehicleID):
            HostedVehicleSettings(
                model: VehicleSettingsModel(repository: repository, vehicleID: vehicleID, limits: limits),
                path: $path,
                onDeleted: onVehiclesChanged,
                onClose: onClose
            )
        case .addVehicle:
            HostedAddVehicle(
                catalog: AddVehicleModel(repository: repository, catalog: catalog, limits: limits),
                path: $path,
                onAdded: onVehiclesChanged,
                onClose: onClose
            )
        }
    }
}

/// Ev sahibinin yolundan son sayfayı çıkarır.
@MainActor
private func popHost(_ path: Binding<NavigationPath>) {
    guard !path.wrappedValue.isEmpty else { return }
    path.wrappedValue.removeLast()
}

/// Araç ayarları, ev sahibinin yığınında. Bildirim her sayfanın altında görünür: ev sahibinin yığınına
/// bindirilecek ortak bir kap yoktur.
private struct HostedVehicleSettings: View {
    @State private var model: VehicleSettingsModel
    @State private var valueTarget: ValueEditTarget?
    @Binding var path: NavigationPath
    let onDeleted: () -> Void
    let onClose: () -> Void

    init(
        model: VehicleSettingsModel,
        path: Binding<NavigationPath>,
        onDeleted: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        _path = path
        self.onDeleted = onDeleted
        self.onClose = onClose
    }

    var body: some View {
        flow.settings(onBack: { popHost($path) }, onEdit: { valueTarget = $0 })
            .garageNotice(model.notice, onDismiss: model.dismissNotice)
            .navigationDestination(for: VehicleSettingsFlow.Destination.self) { destination in
                flow.destination(destination)
                    .garageNotice(model.notice, onDismiss: model.dismissNotice)
            }
            .vehicleValueEditor($valueTarget, model: model)
            .task { await model.load() }
    }

    private var flow: VehicleSettingsFlow {
        VehicleSettingsFlow(
            model: model,
            push: { path.append($0) },
            pop: { popHost($path) },
            onClose: onClose,
            onDeleted: onDeleted
        )
    }
}

/// "Araç ekle", ev sahibinin yığınında.
private struct HostedAddVehicle: View {
    @State private var catalog: AddVehicleModel
    @Binding var path: NavigationPath
    let onAdded: () -> Void
    let onClose: () -> Void

    init(
        catalog: AddVehicleModel,
        path: Binding<NavigationPath>,
        onAdded: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        _catalog = State(initialValue: catalog)
        _path = path
        self.onAdded = onAdded
        self.onClose = onClose
    }

    var body: some View {
        flow.brands(onBack: { popHost($path) })
            .garageNotice(catalog.notice, onDismiss: catalog.dismissNotice)
            .navigationDestination(for: AddVehicleFlow.Destination.self) { destination in
                flow.destination(destination)
                    .garageNotice(catalog.notice, onDismiss: catalog.dismissNotice)
            }
    }

    private var flow: AddVehicleFlow {
        AddVehicleFlow(
            catalog: catalog,
            push: { path.append($0) },
            pop: { popHost($path) },
            onAdded: onAdded,
            onClose: onClose
        )
    }
}
