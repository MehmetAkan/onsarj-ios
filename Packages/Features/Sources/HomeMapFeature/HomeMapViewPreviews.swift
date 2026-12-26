import CoreLocation
import DesignSystem
import LocationKit
import OnsarjDomain
import SwiftUI

#if DEBUG
/// CLAUDE.md 6.7 test matrisi: iPhone SE ve Pro Max × `Large` ve `xxxLarge` × açık ve koyu tema,
/// orta kademede. Ayrıca iki kademe, en zor durum olan SE + `xxxLarge` üzerinde.
///
/// Önizlemede harita çizilmeyebilir: Mapbox token'ı ve ağ gerekir. Butonlar ve sayfa görünür.
struct HomeMapViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let schemes: [ColorScheme] = [.light, .dark]
    private static let detents: [HomeMapModel.SheetDetent] = [.collapsed, .medium]

    static var previews: some View {
        Group {
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    ForEach(schemes, id: \.self) { scheme in
                        screen(detent: .medium)
                            .environment(\.dynamicTypeSize, typeSize)
                            .preferredColorScheme(scheme)
                            .previewDevice(PreviewDevice(rawValue: device))
                            .previewDisplayName("\(device) · \(typeSize) · \(scheme == .dark ? "koyu" : "açık")")
                    }
                }
            }
            ForEach(detents, id: \.self) { detent in
                screen(detent: detent)
                    .environment(\.dynamicTypeSize, .xxxLarge)
                    .previewDevice(PreviewDevice(rawValue: devices[0]))
                    .previewDisplayName("Kademe: \(detent) · SE · xxxLarge")
            }
        }
    }

    @MainActor
    private static func screen(detent: HomeMapModel.SheetDetent) -> some View {
        let model = HomeMapModel(locationSource: PreviewLocationSource(), stationRepository: PreviewStationRepository())
        model.sheetDetent = detent
        let vehicleCard = VehicleCardModel(
            repository: PreviewVehicleRepository(content: .vehicle(PreviewVehicleRepository.dolphin)),
            batteryStore: PreviewBatteryLevelStore(percent: nil)
        )
        return HomeMapView(model: model, vehicleCard: vehicleCard)
    }
}

/// Önizleme için istasyon deposu: önizlemede harita çizilmediği için boş.
private struct PreviewStationRepository: StationRepository {
    func stationMap(in box: GeoBoundingBox, zoom: Double) async throws -> StationMapContent { .stations([]) }

    func stationDetail(_ id: Station.ID) async throws -> StationDetail {
        throw StationRepositoryError.stationNotFound
    }
    func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] { [] }
}

/// Önizleme için konum kaynağı: izin sorulmamış, konum yok.
@MainActor
private final class PreviewLocationSource: LocationSource {
    let authorization = LocationAuthorization.notDetermined

    func requestAuthorization() {}

    func authorizationUpdates() -> AsyncStream<LocationAuthorization> {
        AsyncStream { $0.yield(authorization) }
    }

    func locationUpdates() -> AsyncStream<CLLocation> {
        AsyncStream { _ in }
    }
}
#endif
