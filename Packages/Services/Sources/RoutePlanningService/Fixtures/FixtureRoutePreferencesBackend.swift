#if DEBUG
import Foundation
import Networking

/// `-onsarjBackend fixture` için `GET`/`PUT /me/route-preferences` (K-23, K-26): bir backend gibi davranır.
///
/// Kayıt kendi `UserDefaults` suite'inde durur; uygulama yeniden açılınca korunur (kalıcılığı sınayan UI testi).
/// `PUT` sözleşmedeki kurallarla doğrulanır (`422 validation_failed`): durak stratejisi ve kaçınmalar tanımlı
/// değerlerden, ağ kimlikleri UUID, her listede (istasyonlar dahil) en çok 50. Sonra düzeltilir: tekrarlar atılır, iki
/// listede birden geçen ağ tercih edilende kalır; yanıt düzeltilmiş hal ve `updated_at`'tir. Kayıt yoksa `GET`
/// varsayılanları ve `updated_at: null` döner. Fixture istasyon kimlikleri UUID olmadığı için (`st_001`) istasyon
/// kimliği biçimi ve varlığı denetlenmez.
public struct FixtureRoutePreferencesBackend: Sendable {
    public static let suiteName = "onsarj.fixture.routePreferences"
    static let key = "record"
    static let updatedAtKey = "updatedAt"
    static let maximumNetworks = 50
    static let strategies: Set = ["optimal", "fewer", "fewest"]
    static let avoidances = ["tolls", "highways", "ferries", "borders"]

    private let suiteName: String

    /// - Parameter suiteName: Kaydın suite'i; testler kendi suite'ini verir.
    public init(suiteName: String = Self.suiteName) {
        self.suiteName = suiteName
    }

    public var routes: [FixtureTransport.Route] {
        [
            .init(.get, RoutePreferencesRequests.path) { _ in self.get() },
            .init(.put, RoutePreferencesRequests.path) { self.put($0) },
        ]
    }

    /// Kaydı siler (`-onsarjResetRoutePreferences`); sonraki `GET` varsayılanları döner.
    public func reset() {
        let defaults = UserDefaults(suiteName: suiteName)
        defaults?.removeObject(forKey: Self.key)
        defaults?.removeObject(forKey: Self.updatedAtKey)
    }

    private func get() -> FixtureTransport.Response {
        let defaults = UserDefaults(suiteName: suiteName)
        guard let data = defaults?.data(forKey: Self.key),
            let record = try? APIJSON.decoder().decode(UserRoutePreferencesDTO.self, from: data)
        else {
            return Self.stored(Self.defaultRecord, updatedAt: nil)
        }
        return Self.stored(record, updatedAt: defaults?.string(forKey: Self.updatedAtKey))
    }

    private func put(_ request: URLRequest) -> FixtureTransport.Response {
        guard let body = request.httpBody,
            let record = try? APIJSON.decoder().decode(UserRoutePreferencesDTO.self, from: body)
        else {
            return .error(400, code: "invalid_json")
        }
        guard Self.isValid(record) else { return .error(422, code: "validation_failed") }
        let corrected = Self.corrected(record)
        guard let data = try? APIJSON.encoder().encode(corrected) else { return .error(500, code: "internal_error") }
        let updatedAt = Date.now.formatted(.iso8601)
        let defaults = UserDefaults(suiteName: suiteName)
        defaults?.set(data, forKey: Self.key)
        defaults?.set(updatedAt, forKey: Self.updatedAtKey)
        return Self.stored(corrected, updatedAt: updatedAt)
    }

    static func isValid(_ record: UserRoutePreferencesDTO) -> Bool {
        let networks = [record.preferredNetworkIDs, record.avoidedNetworkIDs]
        return strategies.contains(record.chargeStops)
            && record.avoid.allSatisfy(avoidances.contains)
            && (networks + [record.avoidedStationIDs]).allSatisfy { $0.count <= maximumNetworks }
            && networks.joined().allSatisfy { UUID(uuidString: $0) != nil }
    }

    /// Sözleşmedeki düzeltme: tekrarlardan ilki kalır, iki listedeki ağ tercih edilende kalır; kaçınmalar tanım
    /// sırasıyla; istasyonlarda tekrar atılır.
    static func corrected(_ record: UserRoutePreferencesDTO) -> UserRoutePreferencesDTO {
        var seen = Set<String>()
        let preferred = record.preferredNetworkIDs.filter { seen.insert($0.lowercased()).inserted }
        let avoided = record.avoidedNetworkIDs.filter { seen.insert($0.lowercased()).inserted }
        var seenStations = Set<String>()
        return UserRoutePreferencesDTO(
            chargeStops: record.chargeStops, avoid: avoidances.filter(record.avoid.contains),
            preferredNetworkIDs: preferred, avoidedNetworkIDs: avoided,
            avoidedStationIDs: record.avoidedStationIDs.filter { seenStations.insert($0).inserted })
    }

    static let defaultRecord = UserRoutePreferencesDTO(
        chargeStops: "optimal", avoid: [], preferredNetworkIDs: [], avoidedNetworkIDs: [])

    /// `StoredRoutePreferences` yanıtı: kaydın alanları ve `updated_at` (kayıt yoksa `null`).
    private static func stored(_ record: UserRoutePreferencesDTO, updatedAt: String?) -> FixtureTransport.Response {
        guard let data = try? APIJSON.encoder().encode(record),
            var object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        else { return .error(500, code: "internal_error") }
        object["updated_at"] = updatedAt ?? NSNull()
        guard let body = try? JSONSerialization.data(withJSONObject: object, options: .sortedKeys) else {
            return .error(500, code: "internal_error")
        }
        return FixtureTransport.Response(status: 200, body: body)
    }
}
#endif
