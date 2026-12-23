// Debug fixture'ı (K-23, K-26): `-onsarjBackend fixture` kipinde (UI testleri) istasyonlar bu dosyalardan gelir.
// JSON, K-23 ek notu gereği kaynak dosyası değil dizge sabitidir. Adlar, adresler, koordinatlar, üniteler ve puanlar
// ÖRNEKTİR; gerçek istasyonlarla ilgisi yoktur, gerçeklik iddiası taşımaz.
//
// Biçim sözleşmedeki `StationDetail`'dir (`Docs/Backend/onsarj-api.json`). Özetin türetilen alanlarını (`network_name`,
// `network_logo_url`, `max_power_kw`, `connector_types`, `evse_count`, `status`) ve ünite/konnektör kimliklerini
// `FixtureStationBackend` kayıttan üretir. `st_085`–`st_089`.
#if DEBUG
extension FixtureStationRecords {
    static let part5 = """
        [
          {
            "id": "st_085", "name": "Shell Recharge Bozyazı Sahil",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 33.0, "latitude": 36.1,
            "address": "Sahil Yolu, Bozyazı", "city": "Mersin", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-10T07:30:00Z",
            "rating": { "average": 4.3, "count": 18, "distribution": {"1": 0, "2": 0, "3": 0, "4": 13, "5": 5} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 150 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 150 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 150 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 150 } ] }
            ]
          },
          {
            "id": "st_086", "name": "Voltrun Aydıncık Liman",
            "network_id": "4e0c7a10-0000-4000-8000-000000000005", "longitude": 33.32, "latitude": 36.14,
            "address": "Liman Yolu, Aydıncık", "city": "Mersin", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-10T07:30:00Z", "rating": null,
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_087", "name": "Eşarj Silifke Atakent",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 33.8, "latitude": 36.31,
            "address": "Atakent Sahil Yolu, Silifke", "city": "Mersin", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z",
            "rating": { "average": 3.9, "count": 6, "distribution": {"1": 0, "2": 0, "3": 1, "4": 5, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_088", "name": "Trugo Erdemli Sahil",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 34.31, "latitude": 36.6,
            "address": "D400 Karayolu, Erdemli", "city": "Mersin", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 4.3, "count": 20, "distribution": {"1": 0, "2": 0, "3": 0, "4": 14, "5": 6} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] }
            ]
          },
          {
            "id": "st_089", "name": "ZES Mersin Tarsus Yolu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 34.77, "latitude": 36.87,
            "address": "Tarsus Yolu, Akdeniz", "city": "Mersin", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-06T07:30:00Z",
            "rating": { "average": 4.5, "count": 30, "distribution": {"1": 0, "2": 0, "3": 0, "4": 15, "5": 15} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] }
            ]
          }
        ]
        """
}
#endif
