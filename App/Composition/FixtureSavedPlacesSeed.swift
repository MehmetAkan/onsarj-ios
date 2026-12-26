#if DEBUG
import Foundation
import OnsarjCore
import OnsarjDomain

/// UI testleri için kayıtlı yer hazırlığı; yalnızca Debug derlemesinde vardır.
///
/// `-onsarjSavedPlacesScenario home`: Ev (Gaziantep) ve bir diğer yer (Konya) kaydedilir, İş kaydedilmez. Araçtaki
/// açılış listesinde Ev satırının çıktığını, İş satırının çıkmadığını ve diğer yerlerin ayrı listede olduğunu sınayan
/// UI testi içindir. Yalnızca `-onsarjBackend fixture` ile çalışır.
enum FixtureSavedPlacesSeed {
    private static let scenarioKey = "onsarjSavedPlacesScenario"
    private static let home = "home"
    private static let backendKey = "onsarjBackend"
    private static let fixtureBackend = "fixture"

    @MainActor
    static func runIfRequested(dependencies: AppDependencies) async {
        let defaults = UserDefaults.standard
        guard defaults.string(forKey: backendKey) == fixtureBackend, defaults.string(forKey: scenarioKey) == home
        else { return }
        do {
            let places = dependencies.savedPlaces
            _ = try await places.save(
                .home, name: "Gaziantep", address: "Şahinbey, Gaziantep",
                coordinate: GeoCoordinate(latitude: 37.0662, longitude: 37.3833))
            _ = try await places.save(
                .other, name: "Konya otel", address: "Selçuklu, Konya",
                coordinate: GeoCoordinate(latitude: 37.87, longitude: 32.48))
        } catch {
            Log(.places).error("Fixture kayıtlı yerleri hazırlanamadı: \(error)")
        }
    }
}
#endif
