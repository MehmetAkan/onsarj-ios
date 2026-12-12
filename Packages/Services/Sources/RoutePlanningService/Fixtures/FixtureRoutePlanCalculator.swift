// Geçici (K-23, K-26): backend hazır olana kadar planın hesabı. Backend bağlanınca dosya silinir.
//
// Hesap ÖRNEKTİR, gerçek bir batarya modeli değildir; yalnızca ekranın tasarımı ve demo içindir.
#if DEBUG
import Foundation
import OnsarjDomain

/// Bir rotada şarj duraklarını seçer, batarya yüzdelerini ve zamanları hesaplar.
///
/// **Hesap** (`Docs/Backend/routes.md` → Fixture):
/// - Kullanılabilir enerji = kapasite × sağlık; tüketim = profilin kWh/100 km'si × rotanın enerji katsayısı.
/// - Yol uzunluğu = çizginin uzunluğu × rotanın uzunluk katsayısı. Sürüş rotanın sabit ortalama hızıyla (hazır
///   rotalarda JSON'dan, diğerlerinde 80 km/sa). Ara durakta bekleme yok.
/// - Hedefe seçeneğin yedeğiyle (`Option.reservePercent`) varılamıyorsa, ilerideki **müsait** istasyonlardan
///   (boş soketi olan veya canlı verisi olmayan) yedekle varılabilen en uzaktakinde (yoksa en az `%3` ile
///   varılabilen en uzaktakinde) şarj edilir.
///   Hiçbirine varılamıyorsa `unreachable`. Ara duraklar yoldan geçerken kaydedilir; orada şarj ve bekleme yok.
/// - Şarj hedefi seçeneğin hedef yüzdesidir (`Option.targetPercent`); hedefe yedekle varmak için gereken bundan
///   azsa o kadar (+%3).
/// - Şarj gücü = min(istasyon, aracın DC gücü) × 0,85; %80'in üstünde bunun 0,4'ü.
/// - **Durak kuralları** (`StopRules`, isteğin kısıtlarından): zorunlu istasyonda (değiştirilen veya sabitlenen)
///   her zaman durulur; ondan önceki istasyonlar yalnızca oraya varmak için seçilir. Çıkış yüzdesi verilen
///   istasyonda o yüzdeye kadar şarj edilir; en az mola süresi verilen istasyonda süre bundan kısa olmaz.
struct FixtureRoutePlanCalculator {
    /// Planlanacak rota: çizgi, durulacak noktalar ve yol üzerindeki şarj adayları.
    struct Route {
        /// Kalkıştan itibaren km cinsinden konumlar.
        struct Charger {
            let record: FixtureChargerRecord
            let km: Double
            /// Çizgiden uzaklık (km); sapma süresinin hesabı için.
            var offsetKm: Double = 0

            var id: String { record.station.id ?? "" }
        }

        struct RequiredStop {
            let pointIndex: Int
            let km: Double
            let coordinate: GeoCoordinate
        }

        let id: String
        let line: [GeoCoordinate]
        let lengthKm: Double
        let energyFactor: Double
        let averageSpeedKmh: Double
        let origin: GeoCoordinate
        /// Ara duraklar ve hedef (son eleman), rotadaki sırayla.
        let requiredStops: [RequiredStop]
        /// Planlayıcının kendiliğinden seçebileceği adaylar, km sırasıyla.
        var chargers: [Charger]
        /// Alternatif olarak önerilebilecek yakın istasyonlar (adaylar dahil), km sırasıyla. Yalnızca değiştirilen
        /// veya sabitlenen duraklarda plana girerler.
        var nearby: [Charger]
    }

    /// İstasyona özgü kurallar; anahtar istasyon kimliği.
    struct StopRules {
        var forced: Set<String> = []
        var minimumMinutes: [String: Int] = [:]
        var departureTargets: [String: Int] = [:]
    }

    /// Aracın planlamaya giren değerleri.
    struct Vehicle {
        let usableKwh: Double
        let kwhPer100Km: Double
        let maxDcPowerKw: Double?
    }

    /// Hesaplanan bir durak; zamanlar kalkıştan itibaren dakika.
    struct Stop {
        enum Kind {
            case origin
            case required(pointIndex: Int, isDestination: Bool)
            case charge(FixtureChargerRecord, minutes: Int)
        }

        let kind: Kind
        let km: Double
        let coordinate: GeoCoordinate
        let arrivalMinute: Double?
        let departureMinute: Double?
        let arrivalPercent: Int?
        let departurePercent: Int?
    }

    static let floorFraction: Double = 0.03
    static let taperStartFraction: Double = 0.80
    static let chargeEfficiency: Double = 0.85
    static let taperRatio: Double = 0.4
    /// Aracın DC gücü bilinmiyorsa varsayılan (kW).
    static let defaultDcPowerKw: Double = 100

    let route: Route
    let vehicle: Vehicle
    let startPercent: Int
    let option: Option
    var rules = StopRules()

    /// Planın bir seçeneği: şarj durağında ulaşılacak yüzde ve hedefe (ve şarj durağına) varışta kalacak yedek.
    struct Option: Equatable {
        let targetPercent: Int
        let reservePercent: Int
    }

    private var reserveFraction: Double { Double(option.reservePercent) / 100 }

    /// Km başına tüketim (kWh): profilin tüketimi × rotanın enerji katsayısı.
    var kwhPerKm: Double { vehicle.kwhPer100Km / 100 * route.energyFactor }

    /// Duraklar; başlangıç dahil, hedef son eleman. Hedefe hiçbir şarjla varılamıyorsa `RoutePlanError.unreachable`.
    func stops() throws -> [Stop] {
        guard let destination = route.requiredStops.last else { return [] }
        var state = State(soc: vehicle.usableKwh * Double(startPercent) / 100, km: 0, minute: 0)
        var stops = [
            Stop(
                kind: .origin, km: 0, coordinate: route.origin, arrivalMinute: nil, departureMinute: 0,
                arrivalPercent: nil, departurePercent: startPercent)
        ]
        while let charger = try nextStop(toward: destination.km, from: state) {
            stops += passRequiredStops(before: charger.km, state: &state)
            stops.append(charge(at: charger, state: &state))
        }
        return stops + passRequiredStops(before: .infinity, state: &state)
    }

    /// Sıradaki şarj durağı; hedefe kadar gerek yoksa `nil`. İlerideki zorunlu istasyon önce hedef sayılır: yedekle
    /// varılabiliyorsa orası, değilse ondan önceki bir aday, o da yoksa en az taban yüzdeyle varılabiliyorsa yine
    /// orası.
    private func nextStop(toward destinationKm: Double, from state: State) throws -> Route.Charger? {
        let forced = route.chargers.first {
            rules.forced.contains($0.id) && $0.km > state.km && $0.km < destinationKm
        }
        let goal = forced?.km ?? destinationKm
        if canReach(goal, from: state, keeping: reserveFraction) { return forced }
        if let charger = nextCharger(before: goal, from: state) { return charger }
        if canReach(goal, from: state, keeping: Self.floorFraction) { return forced }
        throw RoutePlanError.unreachable
    }

    /// Şarj kararı her zaman hedefe göre verilir; ara duraklar yoldan geçerken kaydedilir. `limit`ten önceki
    /// (hedef dahil) zorunlu noktalara sürer ve onları döner.
    private func passRequiredStops(before limit: Double, state: inout State) -> [Stop] {
        route.requiredStops.filter { $0.km > state.km && $0.km < limit || ($0.km == state.km && state.km == 0) }
            .map { required in
                drive(to: required.km, state: &state)
                let isDestination = required.pointIndex == route.requiredStops.last?.pointIndex
                return Stop(
                    kind: .required(pointIndex: required.pointIndex, isDestination: isDestination), km: required.km,
                    coordinate: required.coordinate, arrivalMinute: state.minute,
                    departureMinute: isDestination ? nil : state.minute, arrivalPercent: percent(state.soc),
                    departurePercent: isDestination ? nil : percent(state.soc))
            }
    }

    // MARK: - Adımlar

    private struct State {
        var soc: Double
        var km: Double
        var minute: Double
    }

    private func canReach(_ km: Double, from state: State, keeping fraction: Double) -> Bool {
        state.soc - (km - state.km) * kwhPerKm >= vehicle.usableKwh * fraction - 1e-9
    }

    /// Sıradaki noktadan önce, yedekle varılabilen en uzak istasyon; yoksa en az taban yüzdeyle varılabilen en uzak.
    private func nextCharger(before limit: Double, from state: State) -> Route.Charger? {
        let ahead = route.chargers.filter { $0.km > state.km + 1 && $0.km < limit && $0.record.availableCount != 0 }
        return ahead.last(where: { canReach($0.km, from: state, keeping: reserveFraction) })
            ?? ahead.last(where: { canReach($0.km, from: state, keeping: Self.floorFraction) })
    }

    private func charge(at charger: Route.Charger, state: inout State) -> Stop {
        drive(to: charger.km, state: &state)
        let arrival = state
        let toDestination = ((route.requiredStops.last?.km ?? charger.km) - charger.km) * kwhPerKm
        let needed = toDestination + vehicle.usableKwh * (reserveFraction + Self.floorFraction)
        let target = min(vehicle.usableKwh * Double(option.targetPercent) / 100, needed)
        let requested = rules.departureTargets[charger.id].map { vehicle.usableKwh * Double($0) / 100 }
        let goal = min(max(state.soc, requested ?? target), vehicle.usableKwh)
        let charging = Int(
            chargingMinutes(from: state.soc, to: goal, powerKw: charger.record.chargerPowerKw).rounded(.up))
        let minutes = max(charging, rules.minimumMinutes[charger.id] ?? 0)
        state.soc = goal
        state.minute += Double(minutes)
        return Stop(
            kind: .charge(charger.record, minutes: minutes), km: charger.km,
            coordinate: charger.record.coordinate, arrivalMinute: arrival.minute, departureMinute: state.minute,
            arrivalPercent: percent(arrival.soc), departurePercent: percent(state.soc))
    }

    private func drive(to km: Double, state: inout State) {
        let distance = km - state.km
        state.soc -= distance * kwhPerKm
        state.minute += distance / route.averageSpeedKmh * 60
        state.km = km
    }

    /// İki enerji düzeyi arasında şarj süresi (dk); %80'in üstü yavaşlar.
    func chargingMinutes(from start: Double, to end: Double, powerKw: Double) -> Double {
        Self.chargingMinutes(from: start, to: end, powerKw: powerKw, vehicle: vehicle)
    }

    static func chargingMinutes(from start: Double, to end: Double, powerKw: Double, vehicle: Vehicle) -> Double {
        let power = min(powerKw, vehicle.maxDcPowerKw ?? Self.defaultDcPowerKw) * Self.chargeEfficiency
        let taper = vehicle.usableKwh * Self.taperStartFraction
        let fast = max(0, min(end, taper) - start)
        let slow = max(0, end - max(start, taper))
        return (fast / power + slow / (power * Self.taperRatio)) * 60
    }

    private func percent(_ soc: Double) -> Int {
        Self.percent(soc, of: vehicle)
    }

    static func percent(_ soc: Double, of vehicle: Vehicle) -> Int {
        min(100, max(0, Int((soc / vehicle.usableKwh * 100).rounded())))
    }

    /// Yolculukta harcanan enerji (kWh): rotanın uzunluğu × tüketim.
    var energyKwh: Double {
        route.lengthKm * kwhPerKm
    }
}
#endif
