import Foundation
import OnsarjDomain

/// Yolculuğun canlı hali (`JourneyLiveUpdating`): uygulama ön plandayken dinlenir, arka plana geçince bağlantı
/// kapanır (konum bildirimi sürer); ön plana dönünce akış yeniden açılır ve ilk olay güncel hali getirir.
///
/// - **Tahmin:** etkin plana ait tahmin alt şeritte varış saatini ve sıradaki durağın bataryasını verir
///   (`NavigationSummary`). Tahmin gelmeyince (`nil`) son tahmin `LiveJourney.forecastLifetime` boyunca kullanılır,
///   sonra planın değerlerine dönülür; böylece değerler bir gelip bir gitmez.
/// - **Bağlantı:** cihazın bağlantısı yokken (`isOffline`) alt şeritte tahminlerin güncel olmadığı yazar; bağlantı
///   gelince kaybolur ve akış kendiliğinden yeniden eşitler (CLAUDE.md 5.5).
/// - **Rezerv uyarısı:** tahmin kalan bir noktaya rezervin altında varılacağını söylerse plan başına bir kez yeni
///   plan istenir ve öneri olarak sunulur (`replanOnRoute`).
/// - **Sunucunun bekleyen planı:** yolculukta bizim istemediğimiz bir `pending_plan_id` görülürse plan alınır ve
///   öneri kartında sunulur; sürücü onaylamadan uygulanmaz. Başka bir kart açıksa sunulmaz, sonraki yolculuk
///   olayında yeniden denenir. Sunulan ya da reddedilen plan bir daha kendiliğinden sunulmaz.
extension NavigationScreenModel {
    /// Etkin plana ait, süresi dolmamış tahmin.
    var liveForecast: JourneyForecast? {
        live.forecast(for: plan.id, now: .now)
    }

    /// Uygulama ön plana (`true`) ya da arka plana (`false`) geçti.
    func setLiveUpdatesActive(_ active: Bool) {
        if active {
            guard liveTask == nil, !isClosed, failure == nil else { return }
            startLive()
        } else {
            stopLive()
        }
    }

    func startLive() {
        startConnectivity()
        liveTask?.cancel()
        let updates = liveUpdates.updates(for: sync.journey.id)
        liveTask = Task { [weak self] in
            for await update in updates {
                await self?.receive(update)
            }
        }
    }

    func stopLive() {
        liveTask?.cancel()
        liveTask = nil
        connectivityTask?.cancel()
        connectivityTask = nil
    }

    private func startConnectivity() {
        connectivityTask?.cancel()
        let updates = connectivity()
        connectivityTask = Task { [weak self] in
            for await isConnected in updates {
                self?.isOffline = !isConnected
            }
        }
    }

    func receive(_ update: JourneyUpdate) async {
        switch update {
        case .journey(let journey):
            sync.adopt(journey)
            await offerServerPlan(journey.pendingPlanID)
        case .forecast(let forecast):
            guard let forecast else { return }
            live.forecast = forecast
            live.receivedAt = .now
            await checkReserve(forecast)
        }
    }

    /// Başka bir kart sürücünün kararını beklemiyorsa yeni öneri sunulabilir.
    private var canPropose: Bool {
        !awaitsDecision && session.status.phase != .arrived && !isClosed
    }

    private func offerServerPlan(_ id: RoutePlan.ID?) async {
        guard let id, id != plan.id, !live.offeredPlans.contains(id), canPropose,
            let newPlan = await updater.pendingPlan(id),
            sync.journey.pendingPlanID == id, newPlan.id != plan.id, canPropose
        else { return }
        propose(newPlan)
    }

    private func checkReserve(_ forecast: JourneyForecast) async {
        let below = forecast.destination.isBelowReserve || forecast.chargeStops.contains { $0.isBelowReserve }
        guard below, forecast.planID == plan.id, forecast.isOnRoute, !live.reserveChecked.contains(plan.id),
            canPropose
        else { return }
        live.reserveChecked.insert(plan.id)
        await replanOnRoute(fallbackBattery: forecast.currentBattery)
    }
}

/// Canlı akıştan kalan: son tahmin ve kendiliğinden sunulmayacak planlar.
struct LiveJourney: Equatable {
    /// Tahmin gelmeyince son tahminin kullanıldığı süre.
    static let forecastLifetime: TimeInterval = 300

    var forecast: JourneyForecast?
    var receivedAt: Date?
    /// Öneri kartında sunulmuş planlar.
    var offeredPlans: Set<RoutePlan.ID> = []
    /// Rezerv uyarısıyla yeni plan istenmiş planlar.
    var reserveChecked: Set<RoutePlan.ID> = []

    /// `planID`'ye ait ve süresi dolmamış tahmin.
    func forecast(for planID: RoutePlan.ID, now: Date) -> JourneyForecast? {
        guard let forecast, forecast.planID == planID, let receivedAt,
            now.timeIntervalSince(receivedAt) <= Self.forecastLifetime
        else { return nil }
        return forecast
    }
}
