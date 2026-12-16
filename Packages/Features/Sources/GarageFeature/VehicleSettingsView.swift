import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Araç ayarları modalının kökü: ayarlar, sürüş profilleri ve profil formu aynı modal içinde yığınla açılır;
/// değerler küçük bir değer modalıyla düzenlenir.
///
/// Uygulama katmanı bu görünümü sunar; ana sayfa onu bilmez (CLAUDE.md 5.3). Her sayfadaki X modalın
/// tamamını kapatır. Araç silinince de `onClose` çağrılır. Tüm sayfalar aynı `VehicleSettingsModel`'i
/// paylaşır.
public struct VehicleSettingsView: View {
    @State private var model: VehicleSettingsModel
    @State private var path: [VehicleSettingsFlow.Destination] = []
    @State private var valueTarget: ValueEditTarget?
    private let onClose: () -> Void

    /// - Parameters:
    ///   - repository: Araç deposu; yazma işlemleri de buradan yapılır.
    ///   - appConfig: Açılış yapılandırması; profil sınırı (`limits.max_profiles`) buradan okunur.
    ///   - vehicleID: Ayarları açılan araç.
    ///   - onClose: X'e dokunuldu veya araç silindi; modal kapatılmalı.
    public init(
        repository: any VehicleRepository,
        appConfig: any AppConfigProviding,
        vehicleID: Vehicle.ID,
        onClose: @escaping () -> Void
    ) {
        let model = VehicleSettingsModel(
            repository: repository, vehicleID: vehicleID, limits: GarageLimits(config: appConfig))
        self.init(model: model, onClose: onClose)
    }

    init(model: VehicleSettingsModel, onClose: @escaping () -> Void) {
        _model = State(initialValue: model)
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack(path: $path) {
            flow.settings(onBack: nil, onEdit: { valueTarget = $0 })
                .navigationDestination(for: VehicleSettingsFlow.Destination.self, destination: flow.destination)
        }
        .garageNotice(model.notice, leadingButton: !path.isEmpty, onDismiss: model.dismissNotice)
        .vehicleValueEditor($valueTarget, model: model)
        .task { await model.load() }
    }

    private var flow: VehicleSettingsFlow {
        VehicleSettingsFlow(model: model, push: { path.append($0) }, pop: pop, onClose: onClose, onDeleted: onClose)
    }

    private func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }
}

/// Garaj sayfalarının üst çubuğu: plan seçenekleriyle aynı `ModalHeader`.
struct GarageHeader: View {
    let title: Text
    var onBack: (() -> Void)?
    let onClose: () -> Void

    var body: some View {
        ModalHeader(
            title,
            backLabel: Text("common.back", bundle: .onsarj),
            onBack: onBack,
            closeLabel: Text("common.close", bundle: .onsarj),
            onClose: onClose
        )
        .background(Theme.backgroundSheet)
    }
}

extension View {
    /// Garaj sayfalarının ortak iskeleti: üst çubuk, sayfa zemini, gizli sistem çubuğu.
    func garagePage(_ title: Text, onBack: (() -> Void)? = nil, onClose: @escaping () -> Void) -> some View {
        safeAreaInset(edge: .top, spacing: 0) {
            GarageHeader(title: title, onBack: onBack, onClose: onClose)
        }
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .hidesNavigationBar()
    }
}
