#if DEBUG
import DesignSystem
import OnsarjDomain
import SwiftUI

/// CLAUDE.md 6.7 test matrisi: sonuç, yükleniyor, ulaşılamıyor ve araç yok × iPhone SE ve Pro Max × `Large` ve
/// `xxxLarge` × açık ve koyu. Sayfa, uygulamadaki gibi içerik yüksekliğinde sistem sayfası olarak sunulur; "Duraklar"
/// büyük kademede durak listesini gösterir.
struct PlanResultPagePreviews: PreviewProvider {
    enum Scenario: String, CaseIterable {
        case plans = "Sonuç"
        case stops = "Duraklar"
        case loading = "Yükleniyor"
        case unreachable = "Ulaşılamıyor"
        case noVehicle = "Araç yok"
    }

    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let schemes: [ColorScheme] = [.light, .dark]

    static var previews: some View {
        ForEach(Scenario.allCases, id: \.self) { scenario in
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    ForEach(schemes, id: \.self) { scheme in
                        PlanResultPreviewHost(scenario: scenario)
                            .environment(\.dynamicTypeSize, typeSize)
                            .preferredColorScheme(scheme)
                            .previewDevice(PreviewDevice(rawValue: device))
                            .previewDisplayName(
                                "\(scenario.rawValue) · \(device) · \(typeSize) · "
                                    + (scheme == .dark ? "koyu" : "açık"))
                    }
                }
            }
        }
    }
}

private struct PlanResultPreviewHost: View {
    let scenario: PlanResultPagePreviews.Scenario
    @State private var model: PlanResultModel
    @State private var saveModel = PlanSaveModel(source: PreviewSavedPlans())
    @State private var height: CGFloat?

    init(scenario: PlanResultPagePreviews.Scenario) {
        self.scenario = scenario
        let content: PreviewRoutePlanner.Content =
            switch scenario {
            case .plans, .noVehicle: .plans
            case .stops: .timeline
            case .loading: .pending
            case .unreachable: .unreachable
            }
        _model = State(
            initialValue: PlanResultModel(
                planner: PreviewRoutePlanner(content: content),
                vehicleRepository: PreviewPlanVehicles(hasVehicle: scenario != .noVehicle),
                batteryStore: PreviewPlanBattery()))
    }

    var body: some View {
        Theme.backgroundPrimary
            .ignoresSafeArea()
            .sheet(isPresented: .constant(true)) {
                PlanResultPage(
                    title: "Gaziantep", model: model, saveModel: saveModel, defaultSaveName: "Antalya → Gaziantep",
                    isExpanded: scenario == .stops,
                    origin: RoutePoint(kind: .currentLocation), onBack: {}, onPlanOptions: {}, onAddVehicle: {},
                    onStartDriving: { _ in }, onSelectStop: { _ in }, onShowMap: {}, onInspectStop: { _ in },
                    onFindAlternatives: { _ in },
                    onIdealHeightChange: { height = $0 }
                )
                .presentationDetents(scenario == .stops ? [.large] : [height.map { .height($0) } ?? .medium])
                .task {
                    if let draft = RouteDraft(points: [
                        RoutePoint(kind: .currentLocation),
                        RoutePoint(
                            kind: .place(
                                name: "Gaziantep", subtitle: nil,
                                coordinate: GeoCoordinate(latitude: 37.07, longitude: 37.38))),
                    ]) {
                        model.request(.init(draft: draft, preferences: .default), currentLocation: nil)
                    }
                }
            }
    }
}
#endif
