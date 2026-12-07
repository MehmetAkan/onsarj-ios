import OnsarjDomain
import SwiftUI

/// Araç ayarları veya "Araç ekle", başka bir özelliğin gezinme yığınında (ör. Ayarlar) — yığınsız giriş.
///
/// Kendi `NavigationStack`'ini kurmaz: ev sahibinin yığınına itilmiş bir sayfa olarak çizilir ve alt sayfalarını
/// ev sahibinin yoluna (`path`) iter. Sayfalar ana sayfadan açılan modallarla (`VehicleSettingsView`,
/// `GarageView`) aynıdır (`VehicleSettingsFlow`, `AddVehicleFlow`); yalnızca yığının sahibi farklıdır. Kökteki geri
/// oku ev sahibinin yolundan bu sayfayı çıkarır. Her sayfadaki X, araç silinince ve araç eklenince `onClose`
/// çağrılır (ev sahibi modalın tamamını kapatır). Yöntem: CLAUDE.md 5.3 notu.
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
    @Binding private var path: NavigationPath
    private let onClose: () -> Void

    /// - Parameters:
    ///   - entry: İlk sayfa.
    ///   - repository: Araç deposu.
    ///   - catalog: Araç kataloğu ("Araç ekle" için).
    ///   - path: Ev sahibi yığının yolu; bu sayfa onun son öğesidir.
    ///   - onClose: X'e dokunuldu, araç silindi veya eklendi; ev sahibi modalı kapatmalı.
    public init(
        entry: Entry,
        repository: any VehicleRepository,
        catalog: any VehicleCatalog,
        path: Binding<NavigationPath>,
        onClose: @escaping () -> Void
    ) {
        self.entry = entry
        self.repository = repository
        self.catalog = catalog
        _path = path
        self.onClose = onClose
    }

    public var body: some View {
        switch entry {
        case .vehicleSettings(let vehicleID):
            HostedVehicleSettings(
                model: VehicleSettingsModel(repository: repository, vehicleID: vehicleID),
                path: $path,
                onClose: onClose
            )
        case .addVehicle:
            HostedAddVehicle(
                catalog: AddVehicleModel(repository: repository, catalog: catalog),
                path: $path,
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
    let onClose: () -> Void

    init(model: VehicleSettingsModel, path: Binding<NavigationPath>, onClose: @escaping () -> Void) {
        _model = State(initialValue: model)
        _path = path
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
        VehicleSettingsFlow(model: model, push: { path.append($0) }, pop: { popHost($path) }, onClose: onClose)
    }
}

/// "Araç ekle", ev sahibinin yığınında.
private struct HostedAddVehicle: View {
    @State private var catalog: AddVehicleModel
    @Binding var path: NavigationPath
    let onClose: () -> Void

    init(catalog: AddVehicleModel, path: Binding<NavigationPath>, onClose: @escaping () -> Void) {
        _catalog = State(initialValue: catalog)
        _path = path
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
            onAdded: onClose,
            onClose: onClose
        )
    }
}
