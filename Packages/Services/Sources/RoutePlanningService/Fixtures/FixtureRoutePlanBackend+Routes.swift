// Geçici (K-23, K-26): fixture planının rotaları ve şarj adayları. Backend bağlanınca dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain

extension FixtureRoutePlanBackend {
    private struct ChargerCatalog: Decodable {
        struct RouteChargers: Decodable {
            let routeId: String
            let energyFactor: Double
            let lengthFactor: Double
            let averageSpeedKmh: Double
            let chargers: [String]
            let alternativeRouteIds: [String]
        }

        let routes: [RouteChargers]
        let chargers: [FixtureChargerRecord]
    }

    /// Rotanın hesaba giren katsayıları: enerji, yol uzunluğu (çizgiye oranla) ve ortalama hız (km/sa).
    struct RouteProfile {
        let energyFactor: Double
        let lengthFactor: Double
        let averageSpeedKmh: Double
    }

    /// Üretilen rotanın ortalama hızı (km/sa); ön rotanınkiyle aynı.
    static let generatedAverageSpeedKmh = FixtureRouteBackend.averageSpeedKmh
    /// Üretilen rotada iki şarj adayı arasındaki uzaklık (km).
    static let generatedChargerSpacingKm: Double = 70
    /// Üretilen adayların ağları: kimlik, ad, logo adı (şarj ağı kataloğuyla aynı kimlikler).
    private static let generatedNetworks = [
        PlanStationDTO.Network(id: "net_zes", name: "ZES", logoUrl: "operator-zes"),
        PlanStationDTO.Network(id: "net_trugo", name: "Trugo", logoUrl: "operator-togg"),
        PlanStationDTO.Network(id: "net_esarj", name: "Eşarj", logoUrl: "operator-esarj"),
        PlanStationDTO.Network(id: "net_shell", name: "Shell Recharge", logoUrl: "operator-shell"),
    ]
    private static let generatedPowers: [Double] = [60, 120, 180, 300]

    /// İstenen noktalar için denenecek rotalar: ilki asıl rota, sonrakiler alternatif rotalar (yalnızca hazır
    /// rotalarda). Hazır rotası olmayan noktalarda çizgi ön rotanın üretilen çizgisidir, adaylar çizgi boyunca
    /// sabit aralıkla ve noktaların koordinatından türetilen tohumla üretilir.
    static func routes(for coordinates: [GeoCoordinate]) throws -> [FixtureRoutePlanCalculator.Route] {
        let catalog = try JSONDecoder().decode(ChargerCatalog.self, from: Data(chargersJSON.utf8))
        if let known = try FixtureRouteBackend.knownRoute(for: coordinates),
            let chargers = catalog.routes.first(where: { $0.routeId == known.id })
        {
            let primary = route(id: known.id, line: known.geometry, coordinates: coordinates, catalog: catalog)
            let alternatives = try chargers.alternativeRouteIds.compactMap { id -> FixtureRoutePlanCalculator.Route? in
                guard let start = coordinates.first, let end = coordinates.last,
                    let line = try FixtureRouteBackend.knownRoute(id: id, from: start, to: end)
                else { return nil }
                return route(id: id, line: line, coordinates: [start, end], catalog: catalog)
            }
            return [primary] + alternatives
        }
        let line =
            try FixtureRouteBackend.knownGeometry(for: coordinates)
            ?? FixtureRouteBackend.smoothLine(through: coordinates)
        return [generatedRoute(line: line, coordinates: coordinates)]
    }

    /// Plan çizgisi: seçeneğin rotasının çizgisi.
    static func line(for routeID: String, coordinates: [GeoCoordinate]) throws -> [GeoCoordinate] {
        try routes(for: coordinates).first { $0.id == routeID }?.line ?? []
    }

    private static func route(
        id: String, line: [GeoCoordinate], coordinates: [GeoCoordinate], catalog: ChargerCatalog
    ) -> FixtureRoutePlanCalculator.Route {
        let config = catalog.routes.first { $0.routeId == id }
        let records = (config?.chargers ?? []).compactMap { id in catalog.chargers.first { $0.station.id == id } }
        return makeRoute(
            id: id, line: line, coordinates: coordinates,
            profile: RouteProfile(
                energyFactor: config?.energyFactor ?? 1, lengthFactor: config?.lengthFactor ?? 1,
                averageSpeedKmh: config?.averageSpeedKmh ?? generatedAverageSpeedKmh),
            records: records)
    }

    private static func generatedRoute(
        line: [GeoCoordinate], coordinates: [GeoCoordinate]
    ) -> FixtureRoutePlanCalculator.Route {
        let distances = cumulativeKm(line)
        let total = distances.last ?? 0
        let seed = Int(coordinates.reduce(0) { $0 + abs($1.latitude) + abs($1.longitude) } * 1000) % 997
        var records: [FixtureChargerRecord] = []
        var mark = generatedChargerSpacingKm
        while mark < total - generatedChargerSpacingKm / 2 {
            if let index = distances.firstIndex(where: { $0 >= mark }) {
                records.append(generatedCharger(number: records.count + 1, seed: seed, at: line[index]))
            }
            mark += generatedChargerSpacingKm
        }
        return makeRoute(
            id: "generated-\(seed)", line: line, coordinates: coordinates,
            profile: RouteProfile(energyFactor: 1, lengthFactor: 1, averageSpeedKmh: generatedAverageSpeedKmh),
            records: records)
    }

    /// Üretilen aday; değerler sırasından ve tohumdan türetilir, müsait soket sayısı müsaitlikle uyumludur.
    private static func generatedCharger(number: Int, seed: Int, at coordinate: GeoCoordinate) -> FixtureChargerRecord {
        let network = generatedNetworks[(seed + number) % generatedNetworks.count]
        let total = 2 + (seed + number) % 4
        let availabilities: [(String, Int?)] = [("available", total), ("partial", total / 2), ("unknown", nil)]
        let (availability, available) = availabilities[(seed + 2 * number) % availabilities.count]
        return FixtureChargerRecord(
            station: PlanStationDTO(
                id: "st_plan_\(seed)_\(number)", name: "\(network.name ?? "") Yol Üstü \(number)",
                network: network,
                coordinate: RouteCoordinateDTO(latitude: coordinate.latitude, longitude: coordinate.longitude),
                availability: availability),
            chargerPowerKw: generatedPowers[(seed + number) % generatedPowers.count], availableCount: available,
            totalCount: total, amenities: (seed + number).isMultiple(of: 2) ? ["food", "restroom"] : ["parking"],
            rating: nil)
    }

    /// Noktaları ve adayları çizgiye yerleştirir: her biri en yakın çizgi köşesinin kalkıştan uzaklığını alır.
    /// İstenen noktalar sırayla aranır (rota geri dönmez).
    private static func makeRoute(
        id: String,
        line: [GeoCoordinate],
        coordinates: [GeoCoordinate],
        profile: RouteProfile,
        records: [FixtureChargerRecord]
    ) -> FixtureRoutePlanCalculator.Route {
        let distances = cumulativeKm(line).map { $0 * profile.lengthFactor }
        var searchStart = 0
        var required: [FixtureRoutePlanCalculator.Route.RequiredStop] = []
        for (pointIndex, coordinate) in coordinates.enumerated().dropFirst() {
            let isLast = pointIndex == coordinates.count - 1
            let index = isLast ? line.count - 1 : nearestIndex(to: coordinate, in: line, from: searchStart)
            searchStart = index
            required.append(.init(pointIndex: pointIndex, km: distances[index], coordinate: coordinate))
        }
        let chargers =
            records.map { record in
                FixtureRoutePlanCalculator.Route.Charger(
                    record: record, km: distances[nearestIndex(to: record.coordinate, in: line, from: 0)])
            }
            .sorted { $0.km < $1.km }
        return FixtureRoutePlanCalculator.Route(
            id: id, line: line, lengthKm: distances.last ?? 0, energyFactor: profile.energyFactor,
            averageSpeedKmh: profile.averageSpeedKmh,
            origin: coordinates.first ?? line.first ?? GeoCoordinate(latitude: 0, longitude: 0),
            requiredStops: required, chargers: chargers)
    }

    private static func cumulativeKm(_ line: [GeoCoordinate]) -> [Double] {
        line.indices.reduce(into: [Double]()) { result, index in
            result.append(
                index == 0 ? 0 : result[index - 1] + GeoDistance.kilometers(from: line[index - 1], to: line[index]))
        }
    }

    private static func nearestIndex(to coordinate: GeoCoordinate, in line: [GeoCoordinate], from start: Int) -> Int {
        line.indices.dropFirst(start)
            .min {
                GeoDistance.kilometers(from: line[$0], to: coordinate)
                    < GeoDistance.kilometers(from: line[$1], to: coordinate)
            }
            ?? start
    }
}
#endif
