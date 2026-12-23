import Foundation
import Networking
import OnsarjDomain
import Testing
import os

@testable import VehicleService

@Suite("Araç kataloğu")
struct VehicleCatalogTests {
    private static let byd = VehicleModel(
        id: VehicleModel.ID("dolphin"), brandID: VehicleBrand.ID("byd"), name: "Dolphin", bodyType: .hatchback)

    /// Test ortamındaki gerçek yanıtın biçimi (`VehicleVariant`): biri atıflı, biri atıfsız ve adsız.
    private static let variantsJSON = """
        {"variants":[
          {"id":"v-1","make":"BYD","model":"Dolphin","variant":"Boost","model_year":2025,"body_type":"hatchback",
           "battery_capacity_kwh":44,"range_km":260,"consumption_wh_per_km":170,"connectors":["type2","ccs2","x"],
           "max_ac_power_kw":11,"max_dc_power_kw":88,"image_url":null,"data_quality":"estimated","revision":1,
           "source":"openev","attribution":"OpenEV Data (CDLA-Permissive-2.0)"},
          {"id":"v-2","make":"BYD","model":"Dolphin","variant":null,"model_year":2024,"body_type":"hatchback",
           "battery_capacity_kwh":60.5,"range_km":340,"consumption_wh_per_km":183,"connectors":["ccs2"],
           "max_ac_power_kw":null,"max_dc_power_kw":88,"image_url":"https://img.example/v2.png",
           "data_quality":"official","revision":2,"source":"curated","attribution":null}
        ]}
        """

    @Test("Varyant eşlemesi: Wh/km → kWh/100 km, atıf, adsız varyant, model bağlamı, istek yolu")
    func variantMapping() async throws {
        let harness = try VehicleHarness { _, _ in URLProtocolStub.Reply(200, json: Self.variantsJSON) }
        let variants = try await RemoteVehicleCatalog(client: harness.client).variants(of: Self.byd)

        #expect(harness.sent == ["GET /vehicle-catalog/brands/byd/models/dolphin/variants"])
        #expect(variants.map(\.referenceConsumptionKwhPer100Km) == [17.0, 18.3])
        #expect(variants.map(\.attribution) == ["OpenEV Data (CDLA-Permissive-2.0)", nil])
        #expect(variants.map(\.name) == ["Boost", nil])
        #expect(variants.allSatisfy { $0.modelID == Self.byd.id })
        #expect(variants[0].connectors == [.type2, .ccs2])
        #expect(variants[1].imageURL == URL(string: "https://img.example/v2.png"))
    }

    @Test("Markalar ve modeller eşlenir; logo sözleşmede yok")
    func brandsAndModels() async throws {
        let harness = try VehicleHarness { _, path in
            path == "/vehicle-catalog/brands"
                ? URLProtocolStub.Reply(200, json: #"{"brands":[{"id":"byd","name":"BYD","model_count":7}]}"#)
                : URLProtocolStub.Reply(
                    200,
                    json: #"{"models":[{"id":"seal","brand_id":"byd","name":"Seal","body_type":"limo","#
                        + #""variant_count":3}]}"#
                )
        }
        let catalog = RemoteVehicleCatalog(client: harness.client)
        let brand = try #require(try await catalog.brands().first)
        let model = try #require(try await catalog.models(of: brand.id).first)

        #expect(brand == VehicleBrand(id: VehicleBrand.ID("byd"), name: "BYD", logoURL: nil, modelCount: 7))
        #expect(model.brandID == brand.id)
        #expect(model.bodyType == .other)
    }

    @Test("Yanıtlar bellekte tutulur: aynı liste ikinci kez istenmez; başarısız istek tutulmaz")
    func responsesAreCached() async throws {
        let failures = FailureCounter(failing: 1)
        let harness = try VehicleHarness { _, _ in
            failures.next()
                ? VehicleHarness.error(503, "service_unavailable")
                : URLProtocolStub.Reply(200, json: #"{"brands":[]}"#)
        }
        let catalog = RemoteVehicleCatalog(client: harness.client)

        await #expect(throws: APIError.self) { try await catalog.brands() }
        _ = try await catalog.brands()
        _ = try await catalog.brands()
        #expect(harness.sent == ["GET /vehicle-catalog/brands", "GET /vehicle-catalog/brands"])
    }

    @Test("Eşleme: eksik alan hangi kaydın hangi alanı olduğunu söyler")
    func mappingError() {
        let list = VehicleBrandListDTO(brands: [VehicleBrandDTO(id: "b", name: "B", modelCount: nil)])
        #expect(throws: VehicleCatalogMappingError(record: .brand, index: 0, field: "model_count")) {
            try VehicleCatalogMapper.brands(from: list)
        }
    }

    @Test("Tüketim dönüşümü bir ondalığa yuvarlanır", arguments: [(183, 18.3), (155, 15.5), (170, 17.0), (0, 0.0)])
    func consumptionConversion(whPerKm: Int, expected: Double) {
        #expect(VehicleCatalogMapper.kwhPer100Km(whPerKm: whPerKm) == expected)
    }

    #if DEBUG
    @Test("Fixture katalog: marka ve model sayıları tutarlı, markalar sıralı, varyantlar yeniden eskiye")
    func fixtureCatalogIsConsistent() async throws {
        let catalog = FixtureVehicleHarness().catalog
        let brands = try await catalog.brands()
        #expect(brands.map(\.name) == brands.map(\.name).sorted { $0.localizedCompare($1) == .orderedAscending })
        for brand in brands {
            let models = try await catalog.models(of: brand.id)
            #expect(models.count == brand.modelCount, "\(brand.name)")
            for model in models {
                let variants = try await catalog.variants(of: model)
                #expect(!variants.isEmpty, "\(model.name)")
                #expect(variants.map(\.modelYear) == variants.map(\.modelYear).sorted(by: >))
            }
        }
    }
    #endif
}

/// İlk `failing` çağrıda `true` döner.
private final class FailureCounter: Sendable {
    private let remaining: OSAllocatedUnfairLock<Int>

    init(failing: Int) {
        remaining = OSAllocatedUnfairLock(initialState: failing)
    }

    func next() -> Bool {
        remaining.withLock { count in
            defer { count -= 1 }
            return count > 0
        }
    }
}
