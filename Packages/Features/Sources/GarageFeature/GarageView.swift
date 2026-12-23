import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Araçlarınız" ve "Araç ekle" modalının kökü.
///
/// - `.vehicles`: araç listesiyle, içerik yüksekliğinde açılır (araç çoksa büyür, liste kayar).
///   "Yeni araç ekle" aynı modal içinde markalara geçer ve modal tam yüksekliğe çıkar; geri ile listeye
///   dönülünce yeniden içerik yüksekliğine iner.
/// - `.addVehicle`: doğrudan markalarla, tam yükseklikte açılır; markalarda geri düğmesi yoktur.
///
/// Araç seçilince `onClose`, eklenince `onAdded` çağrılır; uygulama katmanı modalı kapatır ve ana sayfa
/// kartını yeniden yükler (eklemede ana haritada "Araç eklendi" bildirimi de gösterir).
public struct GarageView: View {
    /// Modalın açıldığı yer.
    public enum Start: Sendable, Hashable {
        /// Kartın adı ve okundan: "Araçlarınız".
        case vehicles
        /// Araç yokken kartın "Araç ekle"sinden: markalar.
        case addVehicle
    }

    @State private var garage: GarageModel
    @State private var catalog: AddVehicleModel
    @State private var path: [AddVehicleFlow.Destination] = []
    @State private var fittedHeight: CGFloat?
    @State private var detent = PresentationDetent.large
    private let start: Start
    private let onAdded: () -> Void
    private let onClose: () -> Void

    /// - Parameters:
    ///   - repository: Araç deposu; varsayılan seçme ve ekleme buradan yapılır.
    ///   - catalog: Araç kataloğu.
    ///   - appConfig: Açılış yapılandırması; garaj sınırı (`limits.max_vehicles`) buradan okunur.
    ///   - start: Modalın ilk sayfası.
    ///   - onAdded: Araç eklendi; modal kapatılmalı.
    ///   - onClose: X'e dokunuldu veya araç seçildi; modal kapatılmalı.
    public init(
        repository: any VehicleRepository,
        catalog: any VehicleCatalog,
        appConfig: any AppConfigProviding,
        start: Start,
        onAdded: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        _garage = State(initialValue: GarageModel(repository: repository))
        _catalog = State(
            initialValue: AddVehicleModel(
                repository: repository, catalog: catalog, limits: GarageLimits(config: appConfig)))
        self.start = start
        self.onAdded = onAdded
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack(path: $path) {
            root.navigationDestination(for: AddVehicleFlow.Destination.self, destination: flow.destination)
        }
        .garageNotice(garage.notice ?? catalog.notice, leadingButton: !path.isEmpty) {
            garage.dismissNotice()
            catalog.dismissNotice()
        }
        .presentationDetents(detents, selection: $detent)
        .onChange(of: path) { updateDetent() }
        .onChange(of: fittedHeight) { updateDetent() }
    }

    @ViewBuilder private var root: some View {
        switch start {
        case .vehicles:
            VehicleListPage(
                model: garage,
                onAddNew: { path.append(.brands) },
                onClose: onClose,
                onIdealHeightChange: { fittedHeight = $0 }
            )
        case .addVehicle:
            flow.brands(onBack: nil)
        }
    }

    private var flow: AddVehicleFlow {
        AddVehicleFlow(catalog: catalog, push: { path.append($0) }, pop: pop, onAdded: onAdded, onClose: onClose)
    }

    /// Araç listesinde içerik yüksekliği, katalog sayfalarında tam yükseklik.
    private var detents: Set<PresentationDetent> {
        start == .vehicles ? [fittedDetent, .large] : [.large]
    }

    private var fittedDetent: PresentationDetent {
        fittedHeight.map { .height($0) } ?? .medium
    }

    private func updateDetent() {
        detent = start == .vehicles && path.isEmpty ? fittedDetent : .large
    }

    private func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }
}
