// Geçici (K-23, K-26): fixture planının rotaları ve şarj adayları. Backend bağlanınca dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain
import StationDTO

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
        var chargers: [FixtureChargerRecord]
    }

    private struct ChargerList: Decodable {
        let chargers: [FixtureChargerRecord]
    }

    /// Şarj adayları ve yol kenarı kayıtları (`roadsideChargersJSON`) tek katalogda.
    private static func chargerCatalog() throws -> ChargerCatalog {
        let decoder = JSONDecoder()
        var catalog = try decoder.decode(ChargerCatalog.self, from: Data(chargersJSON.utf8))
        catalog.chargers += try decoder.decode(ChargerList.self, from: Data(roadsideChargersJSON.utf8)).chargers
        return catalog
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
        ChargingNetworkDTO(id: "4e0c7a10-0000-4000-8000-000000000001", name: "ZES", logoURL: "operator-zes"),
        ChargingNetworkDTO(id: "4e0c7a10-0000-4000-8000-000000000002", name: "Trugo", logoURL: "operator-togg"),
        ChargingNetworkDTO(id: "4e0c7a10-0000-4000-8000-000000000004", name: "Eşarj", logoURL: "operator-esarj"),
        ChargingNetworkDTO(
            id: "4e0c7a10-0000-4000-8000-000000000003", name: "Shell Recharge", logoURL: "operator-shell"),
    ]
    private static let generatedPowers: [Double] = [60, 120, 180, 300]
    /// Hazır rotada, adaylar dışındaki fixture istasyonlarının yakın sayılması için çizgiye en çok uzaklık (km).
    static let nearbyRadiusKm: Double = 30

    /// İstenen noktalar için denenecek rotalar: ilki asıl rota, sonrakiler alternatif rotalar (yalnızca hazır
    /// rotalarda). Hazır rotası olmayan noktalarda çizgi ön rotanın üretilen çizgisidir, adaylar çizgi boyunca
    /// sabit aralıkla ve noktaların koordinatından türetilen tohumla üretilir.
    static func routes(for coordinates: [GeoCoordinate]) throws -> [FixtureRoutePlanCalculator.Route] {
        let catalog = try chargerCatalog()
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
        let nearby = catalog.chargers.filter { offsetKm(of: $0.coordinate, from: line) <= nearbyRadiusKm }
        return makeRoute(
            id: id, line: line, coordinates: coordinates,
            profile: RouteProfile(
                energyFactor: config?.energyFactor ?? 1, lengthFactor: config?.lengthFactor ?? 1,
                averageSpeedKmh: config?.averageSpeedKmh ?? generatedAverageSpeedKmh),
            stations: (records, nearby))
    }

    private static func generatedRoute(
        line: [GeoCoordinate], coordinates: [GeoCoordinate]
    ) -> FixtureRoutePlanCalculator.Route {
        let distances = cumulativeKm(line)
        let total = distances.last ?? 0
        let seed = Int(coordinates.reduce(0) { $0 + abs($1.latitude) + abs($1.longitude) } * 1000) % 997
        var records: [FixtureChargerRecord] = []
        var extras: [FixtureChargerRecord] = []
        var mark = generatedChargerSpacingKm
        while mark < total - generatedChargerSpacingKm / 2 {
            let number = records.count + 1
            if let index = distances.firstIndex(where: { $0 >= mark - generatedChargerSpacingKm / 2 }) {
                extras.append(generatedCharger(number: number, seed: seed, at: line[index], isRestArea: true))
            }
            if let index = distances.firstIndex(where: { $0 >= mark }) {
                records.append(generatedCharger(number: number, seed: seed, at: line[index]))
            }
            mark += generatedChargerSpacingKm
        }
        return makeRoute(
            id: "generated-\(seed)", line: line, coordinates: coordinates,
            profile: RouteProfile(energyFactor: 1, lengthFactor: 1, averageSpeedKmh: generatedAverageSpeedKmh),
            stations: (records, records + extras))
    }

    /// Üretilen aday; değerler sırasından ve tohumdan türetilir, müsait soket sayısı müsaitlikle uyumludur.
    /// `isRestArea` iki aday arasındaki dinlenme tesisidir: planlayıcı kendiliğinden seçmez, yalnızca durak
    /// alternatifidir.
    private static func generatedCharger(
        number: Int, seed: Int, at coordinate: GeoCoordinate, isRestArea: Bool = false
    ) -> FixtureChargerRecord {
        let index = isRestArea ? number + generatedNetworks.count / 2 : number
        let network = generatedNetworks[(seed + index) % generatedNetworks.count]
        let total = 2 + (seed + index) % 4
        let availabilities: [(String, Int?)] = [("available", total), ("partial", total / 2), ("unknown", nil)]
        let (availability, available) = availabilities[(seed + 2 * index) % availabilities.count]
        return FixtureChargerRecord(
            station: FixtureChargerRecord.StationRecord(
                id: isRestArea ? "st_plan_\(seed)_\(number)r" : "st_plan_\(seed)_\(number)",
                name: "\(network.name ?? "") \(isRestArea ? "Dinlenme Tesisi" : "Yol Üstü") \(number)",
                availability: availability,
                network: network,
                coordinate: RouteCoordinateDTO(latitude: coordinate.latitude, longitude: coordinate.longitude)),
            chargerPowerKw: generatedPowers[(seed + index) % generatedPowers.count], availableCount: available,
            totalCount: total, amenities: (seed + index).isMultiple(of: 2) ? ["food", "restroom"] : ["parking"],
            rating: nil)
    }

    /// Noktaları ve adayları çizgiye yerleştirir: her biri en yakın çizgi köşesinin kalkıştan uzaklığını alır.
    /// İstenen noktalar sırayla aranır (rota geri dönmez). `stations.records` planın adayları, `stations.nearby`
    /// durak alternatifi olabilecek yakın istasyonlardır.
    private static func makeRoute(
        id: String,
        line: [GeoCoordinate],
        coordinates: [GeoCoordinate],
        profile: RouteProfile,
        stations: (records: [FixtureChargerRecord], nearby: [FixtureChargerRecord])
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
        let place = { (records: [FixtureChargerRecord]) in
            records.map { record in
                FixtureRoutePlanCalculator.Route.Charger(
                    record: record, km: distances[nearestIndex(to: record.coordinate, in: line, from: 0)],
                    offsetKm: offsetKm(of: record.coordinate, from: line))
            }
            .sorted { $0.km < $1.km }
        }
        return FixtureRoutePlanCalculator.Route(
            id: id, line: line, lengthKm: distances.last ?? 0, energyFactor: profile.energyFactor,
            averageSpeedKmh: profile.averageSpeedKmh,
            origin: coordinates.first ?? line.first ?? GeoCoordinate(latitude: 0, longitude: 0),
            requiredStops: required, chargers: place(stations.records), nearby: place(stations.nearby))
    }

    /// Noktanın çizgiye en kısa uzaklığı (km): her parçaya dik izdüşüm, yerel düzlem yaklaşımıyla.
    static func offsetKm(of point: GeoCoordinate, from line: [GeoCoordinate]) -> Double {
        let kmPerDegree = 111.32
        let scale = cos(point.latitude * .pi / 180)
        let flat = { (coordinate: GeoCoordinate) in
            (
                x: (coordinate.longitude - point.longitude) * kmPerDegree * scale,
                y: (coordinate.latitude - point.latitude) * kmPerDegree
            )
        }
        guard let first = line.first else { return .infinity }
        let origin = flat(first)
        return zip(line, line.dropFirst())
            .reduce(hypot(origin.x, origin.y)) { nearest, segment in
                let (start, end) = (flat(segment.0), flat(segment.1))
                let (dx, dy) = (end.x - start.x, end.y - start.y)
                let length = dx * dx + dy * dy
                let fraction = length > 0 ? min(1, max(0, -(start.x * dx + start.y * dy) / length)) : 0
                return min(nearest, hypot(start.x + fraction * dx, start.y + fraction * dy))
            }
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
