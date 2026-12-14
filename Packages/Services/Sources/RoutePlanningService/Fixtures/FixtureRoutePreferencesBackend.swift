#if DEBUG
import Foundation
import Networking

/// `-onsarjBackend fixture` için `GET`/`PUT /me/route-preferences` (K-23, K-26): bir backend gibi davranır.
///
/// Kayıt kendi `UserDefaults` suite'inde durur; uygulama yeniden açılınca korunur (kalıcılığı sınayan UI testi).
/// `PUT` sözleşmedeki kurallarla doğrulanır (`422 validation_failed`): durak stratejisi ve kaçınmalar tanımlı
/// değerlerden, ağ kimlikleri UUID, her listede en çok 50. Sonra düzeltilir: tekrarlar atılır, iki listede birden geçen
/// ağ tercih edilende kalır; yanıt düzeltilmiş haldir. Kayıt yoksa `GET` varsayılanları döner.
public struct FixtureRoutePreferencesBackend: Sendable {
    public static let suiteName = "onsarj.fixture.routePreferences"
    static let key = "record"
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
        UserDefaults(suiteName: suiteName)?.removeObject(forKey: Self.key)
    }

    private func get() -> FixtureTransport.Response {
        guard let data = UserDefaults(suiteName: suiteName)?.data(forKey: Self.key) else {
            return Self.encoded(Self.defaultRecord)
        }
        return FixtureTransport.Response(status: 200, body: data)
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
        UserDefaults(suiteName: suiteName)?.set(data, forKey: Self.key)
        return FixtureTransport.Response(status: 200, body: data)
    }

    static func isValid(_ record: UserRoutePreferencesDTO) -> Bool {
        let networks = [record.preferredNetworkIDs, record.avoidedNetworkIDs]
        return strategies.contains(record.chargeStops)
            && record.avoid.allSatisfy(avoidances.contains)
            && networks.allSatisfy { $0.count <= maximumNetworks }
            && networks.joined().allSatisfy { UUID(uuidString: $0) != nil }
    }

    /// Sözleşmedeki düzeltme: tekrarlardan ilki kalır, iki listedeki ağ tercih edilende kalır; kaçınmalar tanım
    /// sırasıyla.
    static func corrected(_ record: UserRoutePreferencesDTO) -> UserRoutePreferencesDTO {
        var seen = Set<String>()
        let preferred = record.preferredNetworkIDs.filter { seen.insert($0.lowercased()).inserted }
        let avoided = record.avoidedNetworkIDs.filter { seen.insert($0.lowercased()).inserted }
        return UserRoutePreferencesDTO(
            chargeStops: record.chargeStops, avoid: avoidances.filter(record.avoid.contains),
            preferredNetworkIDs: preferred, avoidedNetworkIDs: avoided)
    }

    static let defaultRecord = UserRoutePreferencesDTO(
        chargeStops: "optimal", avoid: [], preferredNetworkIDs: [], avoidedNetworkIDs: [])

    private static func encoded(_ record: UserRoutePreferencesDTO) -> FixtureTransport.Response {
        guard let data = try? APIJSON.encoder().encode(record) else { return .error(500, code: "internal_error") }
        return FixtureTransport.Response(status: 200, body: data)
    }
}
#endif
