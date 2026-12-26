import AuthFeature
import CarPlayFeature
import CoreLocation
import Foundation
import Localization
import LocationKit
import OnsarjDomain
import SavedPlacesFeature

/// Araçtan başlatmanın (CarPlay 5. adım) uygulamadaki kaynakları: telefondaki Son planlar, Kayıtlı planlar ve
/// yarım kalan yolculuk; plan telefondaki gibi güncel araç, batarya ve tercihlerle hesaplanır, yolculuk telefondaki
/// yoldan başlar (`DriveCoordinator`). Araç sahnesi ve Debug'daki araç önizlemesi aynı kaynakları kullanır.
extension CarPlayLaunchSources {
    @MainActor
    static func app(_ dependencies: AppDependencies) -> CarPlayLaunchSources {
        let drive = dependencies.drive
        let listed = ListedJourney()
        return CarPlayLaunchSources(
            blocker: { await blocker(dependencies) },
            entries: { await entries(dependencies, listed: listed) },
            resume: {
                guard let journey = listed.journey else { return }
                drive.resumeFromCar(journey, dependencies: dependencies)
            },
            planner: CarPlayRoutePlanner(
                vehicles: dependencies.vehicleRepository, batteryStore: dependencies.batteryLevelStore,
                preferences: dependencies.routePreferencesStore, planning: dependencies.routePlanner,
                currentLocation: { @MainActor in await firstLocation(dependencies.locationSource) }),
            start: { plan in await drive.startFromCar(plan, dependencies: dependencies) })
    }

    /// Plan yalnızca kayıtlı kullanıcıya açık (K-30); navigasyon konum izni ister. Oturum hazırlanmadan bakılmaz.
    @MainActor
    private static func blocker(_ dependencies: AppDependencies) async -> CarPlayLaunchBlocker? {
        await dependencies.startBackend()
        if dependencies.authGate.access != .registered { return .signInRequired }
        if dependencies.locationSource.authorization != .authorized { return .locationRequired }
        return nil
    }

    /// Yarım kalan yolculuk telefondaki soruyu açmadan aranır; listeler alınamazsa boş kalır ve liste "alınamadı"
    /// der.
    @MainActor
    private static func entries(
        _ dependencies: AppDependencies, listed: ListedJourney
    ) async -> CarPlayLaunchEntries {
        await dependencies.startBackend()
        let drive = dependencies.drive
        listed.journey = await drive.lookUpResumable(dependencies: dependencies)
        let resume = listed.journey.map { CarPlayResumeEntry(destinationName: $0.destinationName) }
        let recent = try? await dependencies.recentPlans.recentPlans()
        let saved = try? await dependencies.savedPlans.savedPlans()
        return CarPlayLaunchEntries(
            resume: resume, recent: recent?.compactMap(entry) ?? [], saved: saved?.compactMap(entry) ?? [],
            isIncomplete: recent == nil || saved == nil)
    }

    /// Son plan: başlık hedef, alt metin başlangıç. Telefondaki gibi kayıtlı girdi kullanılmaz.
    private static func entry(_ plan: RecentPlan) -> CarPlayPlanEntry? {
        guard let draft = plan.routeDraft else { return nil }
        let origin = plan.origin.name ?? String(localized: "routePlanning.currentLocation", bundle: .onsarj)
        return CarPlayPlanEntry(
            id: "recent-\(plan.id.rawValue)", title: name(plan.destination),
            detail: String(format: String(localized: "carplay.launch.from", bundle: .onsarj), origin), draft: draft,
            savedPlanID: nil)
    }

    /// Kayıtlı plan: başlık kaydın adı, alt metin hedef. "Benim konumum"dan kaydedilmemişse kayıtlı girdiyle
    /// hesaplanır.
    private static func entry(_ plan: SavedPlan) -> CarPlayPlanEntry? {
        guard let draft = plan.routeDraft else { return nil }
        return CarPlayPlanEntry(
            id: "saved-\(plan.id.rawValue)", title: plan.name, detail: name(plan.destination), draft: draft,
            savedPlanID: plan.startsAtCurrentLocation ? nil : plan.id)
    }

    private static func name(_ point: SavedPlan.Point) -> String {
        point.name ?? String(localized: "saved.plans.unnamedPoint", bundle: .onsarj)
    }

    /// Konum akışının ilk değeri; `locationTimeout` içinde gelmezse `nil` (plan "Benim konumum"suz noktalarla yine
    /// istenir).
    @MainActor
    private static func firstLocation(_ source: any LocationSource) async -> GeoCoordinate? {
        let reader = Task { @MainActor () -> GeoCoordinate? in
            for await location in source.locationUpdates() {
                return GeoCoordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
            }
            return nil
        }
        let timer = Task {
            try? await Task.sleep(for: locationTimeout)
            reader.cancel()
        }
        defer { timer.cancel() }
        return await reader.value
    }

    private static let locationTimeout = Duration.seconds(5)
}

/// Araçtaki listede gösterilen yarım kalan yolculuk; telefondaki soru kapansa da satır onu sürdürür.
@MainActor
private final class ListedJourney {
    var journey: ResumableJourney?
}
