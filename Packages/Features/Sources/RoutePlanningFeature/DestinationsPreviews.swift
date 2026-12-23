#if DEBUG
import CoreLocation
import DesignSystem
import OnsarjDomain
import SwiftUI

/// CLAUDE.md 6.7 test matrisi: iki nokta, üç nokta ve konum yok × iPhone SE ve Pro Max × `Large` ve `xxxLarge`
/// × açık ve koyu. Sayfa, uygulamadaki gibi sistem sayfası olarak sunulur. Noktalar önizleme verisidir.
struct DestinationsViewPreviews: PreviewProvider {
    enum Scenario: String, CaseIterable {
        case twoPoints = "İki nokta"
        case threePoints = "Üç nokta"
        case noLocation = "Konum yok"
    }

    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let schemes: [ColorScheme] = [.light, .dark]

    static var previews: some View {
        ForEach(Scenario.allCases, id: \.self) { scenario in
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    ForEach(schemes, id: \.self) { scheme in
                        DestinationsPreviewHost(scenario: scenario)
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

/// Önizlemede Hedefler'i haritanın yerinde düz bir zeminin üstünde, sayfa olarak sunar.
private struct DestinationsPreviewHost: View {
    let scenario: DestinationsViewPreviews.Scenario
    @State private var draft: RouteDraft?

    init(scenario: DestinationsViewPreviews.Scenario) {
        self.scenario = scenario
        let karaman = RoutePoint(
            kind: .place(
                name: "Karaman", subtitle: "Türkiye", coordinate: GeoCoordinate(latitude: 37.1811, longitude: 33.2150)))
        let gaziantep = RoutePoint(
            kind: .place(
                name: "Gaziantep", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.0662, longitude: 37.3833)))
        let points =
            scenario == .threePoints
            ? [RoutePoint(kind: .currentLocation), karaman, gaziantep]
            : [RoutePoint(kind: .currentLocation), gaziantep]
        _draft = State(initialValue: RouteDraft(points: points))
    }

    var body: some View {
        let hasLocation = scenario != .noLocation
        Theme.backgroundPrimary
            .ignoresSafeArea()
            .sheet(isPresented: .constant(true)) {
                if let draft = Binding($draft) {
                    destinations(draft: draft, hasLocation: hasLocation)
                }
            }
    }

    private func destinations(draft: Binding<RouteDraft>, hasLocation: Bool) -> some View {
        DestinationsView(
            draft: draft,
            sources: DestinationsSources(
                estimator: PreviewRouteEstimator(),
                planner: PreviewRoutePlanner(content: .plans),
                vehicleRepository: PreviewPlanVehicles(hasVehicle: true),
                batteryStore: PreviewPlanBattery(),
                locationUpdates: {
                    AsyncStream { continuation in
                        if hasLocation {
                            continuation.yield(CLLocation(latitude: 36.8849, longitude: 30.7046))
                        }
                    }
                },
                preferencesStore: PreviewPreferencesStore.empty,
                networkCatalog: PreviewNetworkCatalog(),
                stationRepository: PreviewStationRepository(),
                savedPlans: PreviewSavedPlans()
            ),
            actions: DestinationsActions(
                onBack: {}, onPick: { _ in }, onAddVehicle: {}, onStartDriving: { _ in }, onPreviewChange: { _ in },
                authorizePlan: { true }),
            stationDetail: { _, _ in EmptyView() }
        )
    }
}
#endif
