// Geçici (K-23, K-26): fixture planının durak kısıtları. Backend bağlanınca dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain

extension FixtureRoutePlanBackend {
    /// İsteğin durak kısıtları, hesaba hazır. Kaçınılanlar bu yolculuğun ve tercihlerdeki kalıcı listenin
    /// birleşimidir.
    struct Constraints {
        var replacements: [String: String]
        let avoided: Set<String>
        let pinned: Set<String>
        let minimumMinutes: [String: Int]
        let departureTargets: [String: Int]
        let sameSideOnly: Bool

        /// Kısıt yoksa boş. Aralık dışı değer (yüzde 0…100 dışı, eksi süre) isteği geçersiz kılar: `unavailable`.
        init(_ dto: RoutePlanConstraintsDTO?, permanentlyAvoided: [String]) throws {
            let minutes = dto?.minimumStopMinutes ?? [:]
            let targets = dto?.departureTargetPercent ?? [:]
            guard minutes.values.allSatisfy({ $0 >= 0 }), targets.values.allSatisfy({ (0...100).contains($0) })
            else { throw RoutePlanError.unavailable }
            replacements = Dictionary(
                (dto?.replacedStops ?? []).map { ($0.originalStationId, $0.replacementStationId) },
                uniquingKeysWith: { _, last in last })
            avoided = Set((dto?.avoidedStationIds ?? []) + permanentlyAvoided)
            pinned = Set(dto?.pinnedStationIds ?? [])
            minimumMinutes = minutes
            departureTargets = targets
            sameSideOnly = dto?.sameSideOnly ?? false
        }

        /// Durağı değiştirir; durak zaten bir değiştirmenin yeniyse o kayıt güncellenir (zincir tek kayda iner).
        func replacing(_ original: String, with replacement: String) -> Constraints {
            var copy = self
            let first = replacements.first { $0.value == original }?.key ?? original
            copy.replacements[first] = replacement
            return copy
        }

        /// Durulması zorunlu istasyonlar: değiştirilen durakların yenileri ve sabitlenenler.
        var forced: Set<String> { pinned.union(replacements.values) }

        var rules: FixtureRoutePlanCalculator.StopRules {
            .init(forced: forced, minimumMinutes: minimumMinutes, departureTargets: departureTargets)
        }
    }

    /// İstasyonun yola göre yanı. Fixture'da yol yönü bilinmez; yan, istasyon kimliğinden türetilen sabit tohumla
    /// seçilir (her açılışta aynı): dörtte ikisi `same_side`, biri `opposite_side`, biri `unknown`. Gerçek değeri
    /// backend hesaplar.
    static func roadSide(of stationID: String) -> String {
        switch stationID.unicodeScalars.reduce(0, { $0 + Int($1.value) }) % 4 {
        case 2: StopAlternativeDTO.oppositeSide
        case 3: "unknown"
        default: StopAlternativeDTO.sameSide
        }
    }
}

extension FixtureRoutePlanCalculator.Route {
    /// Kısıtlara uyan rota: zorunlu istasyonlar (yakın istasyonlardan da) adaylara katılır; kaçınılanlar, yerine
    /// başkası seçilen duraklar ve `sameSideOnly` açıksa karşı yöndekiler adaylardan çıkar. Zorunlu istasyon
    /// çıkarılmaz.
    func constrained(by constraints: FixtureRoutePlanBackend.Constraints) -> Self {
        let forced = constraints.forced
        let removed = constraints.avoided.union(constraints.replacements.keys).subtracting(forced)
        let added = nearby.filter { candidate in
            forced.contains(candidate.id) && !chargers.contains { $0.id == candidate.id }
        }
        let allowed = { (charger: Charger) in
            if forced.contains(charger.id) { return true }
            if removed.contains(charger.id) { return false }
            return !constraints.sameSideOnly
                || FixtureRoutePlanBackend.roadSide(of: charger.id) != StopAlternativeDTO.oppositeSide
        }
        var route = self
        route.chargers = (chargers + added).filter(allowed).sorted { $0.km < $1.km }
        route.nearby = nearby.filter(allowed)
        return route
    }
}
#endif
