#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// Fixture backend'in ortak yardımcıları ve başlangıç verisi.
extension FixtureVehicleBackend {
    static let notFound = FixtureTransport.Response.error(404, code: "not_found")

    /// Garaj uç noktaları `Authorization` ister (misafir token'ı da geçer); yoksa `401 unauthenticated`.
    func authorized(
        _ request: URLRequest,
        _ respond: (URLRequest) -> FixtureTransport.Response
    ) -> FixtureTransport.Response {
        guard request.value(forHTTPHeaderField: "Authorization")?.hasPrefix("Bearer ") == true else {
            return .error(401, code: "unauthenticated")
        }
        return respond(request)
    }

    /// Sözleşmedeki `Error` şemasında `422 validation_failed`; `fields` alan adı → sebep.
    static func invalid(_ fields: [String: String]) -> FixtureTransport.Response {
        let error: [String: Any] = [
            "error": ["code": "validation_failed", "message": "fixture", "fields": fields, "request_id": "fixture"]
        ]
        let body = (try? JSONSerialization.data(withJSONObject: error)) ?? Data()
        return FixtureTransport.Response(status: 422, body: body)
    }

    static func encoded(_ status: Int, _ value: some Encodable) -> FixtureTransport.Response {
        guard let body = try? JSONEncoder().encode(value) else { return .error(500, code: "internal") }
        return FixtureTransport.Response(status: status, body: body)
    }

    static func decoded<Value: Decodable>(_ type: Value.Type, from request: URLRequest) -> Value? {
        request.httpBody.flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    /// Yolun sürüm önekinden sonraki `index`'inci bölümü; ör. "/me/vehicles/{id}" için 2 → kimlik.
    static func segment(_ index: Int, of request: URLRequest) -> String {
        let segments = FixtureTransport.pathSegments(of: request)
        return segments.indices.contains(index) ? segments[index].removingPercentEncoding ?? segments[index] : ""
    }

    /// Backend'in türettiği alanlar: kapasite = varyantın kapasitesi × sağlık (bir ondalık); tüketim (Wh/km) ve menzil
    /// standart profilden.
    static func withDerivedValues(_ vehicle: UserVehicleDTO, nominal: Double) -> UserVehicleDTO {
        var vehicle = vehicle
        let health = Double(vehicle.batteryHealthPercent ?? 100) / 100
        let capacity = (nominal * health * 10).rounded() / 10
        let standard = vehicle.drivingProfiles?.first { $0.isStandard == true }?.consumptionKwhPer100Km ?? 0
        vehicle.batteryCapacityKwh = capacity
        vehicle.consumptionWhPerKm = Int((standard * 10).rounded())
        vehicle.rangeKm = standard > 0 ? Int((capacity / standard * 100).rounded()) : 0
        return vehicle
    }

    /// Başlangıç aracının (BYD Dolphin) varyant kapasitesi; yanıttaki kapasite sağlıkla (%95) 57,5 kWh olur.
    static let initialNominalCapacity = 60.5

    // `color_hex` aracın boya verisidir, arayüz rengi değildir.
    // swiftlint:disable no_hardcoded_hex_color
    static let initialVehicleJSON = """
        {
          "id": "6f1c2a4e-0b7d-4c55-9a31-000000000001",
          "variant_id": "variant_byd_dolphin_standard",
          "make": "BYD",
          "model": "Dolphin",
          "variant": "Standart",
          "model_year": 2023,
          "nickname": null,
          "connectors": ["type2", "ccs2"],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 88,
          "color_hex": "#F2F2F2",
          "body_type": "hatchback",
          "image_url": null,
          "battery_health_percent": 95,
          "consumption_multiplier": 1,
          "is_default": true,
          "created_at": "2026-09-14T08:30:00Z",
          "driving_profiles": [
            {
              "id": "6f1c2a4e-0b7d-4c55-9a31-0000000000a1",
              "name": "Standart",
              "consumption_kwh_per_100km": 17.8,
              "max_speed_kmh": 120,
              "is_standard": true
            },
            {
              "id": "6f1c2a4e-0b7d-4c55-9a31-0000000000a2",
              "name": "Otoyol",
              "consumption_kwh_per_100km": 20.5,
              "max_speed_kmh": 130,
              "is_standard": false
            }
          ],
          "active_profile_id": "6f1c2a4e-0b7d-4c55-9a31-0000000000a1"
        }
        """
    // swiftlint:enable no_hardcoded_hex_color
}
#endif
