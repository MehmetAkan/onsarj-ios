// Debug fixture'ı (K-23, K-26): `-onsarjBackend fixture` kipinde (UI testleri) istasyonlar bu dosyalardan gelir.
// JSON, K-23 ek notu gereği kaynak dosyası değil dizge sabitidir. Adlar, adresler, koordinatlar, üniteler ve puanlar
// ÖRNEKTİR; gerçek istasyonlarla ilgisi yoktur, gerçeklik iddiası taşımaz.
//
// Biçim sözleşmedeki `StationDetail`'dir (`Docs/Backend/onsarj-api.json`). Özetin türetilen alanlarını (`network_name`,
// `network_logo_url`, `max_power_kw`, `connector_types`, `evse_count`, `status`) ve ünite/konnektör kimliklerini
// `FixtureStationBackend` kayıttan üretir. `st_001`–`st_019`.
#if DEBUG
extension FixtureStationRecords {
    static let part1 = """
        [
          {
            "id": "st_001", "name": "Trugo Muratpaşa Lara Yolu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.7452, "latitude": 36.8712,
            "address": "Lara Caddesi No: 112, Muratpaşa", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-11T07:30:00Z", "rating": null,
            "last_charged_at": "2026-12-29T14:00:00Z", "last_successful_charge_at": "2026-12-28T09:00:00Z",
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] }
            ]
          },
          {
            "id": "st_002", "name": "ZES Muratpaşa Kaleiçi Otopark",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.7046, "latitude": 36.8849,
            "address": "Kaleiçi Katlı Otoparkı, Barbaros Mah., Muratpaşa",
            "city": "Antalya", "access_type": "restricted",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z",
            "recent_reports": { "last_reported_at": "2026-12-29T18:00:00Z",
              "kinds": ["out_of_service", "access_problem"], "count_7d": 3, "resolved_at": null },
            "rating": { "average": 4.6, "count": 23, "distribution": {"1": 0, "2": 0, "3": 0, "4": 9, "5": 14} },
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          },
          {
            "id": "st_003", "name": "Eşarj Muratpaşa Işıklar",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 30.7113, "latitude": 36.8889,
            "address": "Işıklar Caddesi No: 41, Muratpaşa", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-05T07:30:00Z", "rating": null,
            "evses": [
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 50 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          },
          {
            "id": "st_004", "name": "Shell Recharge Muratpaşa Fener",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 30.7612, "latitude": 36.8556,
            "address": "Fener Mahallesi, Tekelioğlu Caddesi No: 9, Muratpaşa",
            "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 3.9, "count": 8, "distribution": {"1": 0, "2": 0, "3": 1, "4": 7, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 250 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 250 } ] }
            ]
          },
          {
            "id": "st_005", "name": "Trugo Muratpaşa Güzeloba",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.7898, "latitude": 36.8637,
            "address": "Örnek Sokak No: 136", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-08T07:30:00Z",
            "rating": { "average": 3.9, "count": 35, "distribution": {"1": 0, "2": 0, "3": 4, "4": 31, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] }
            ]
          },
          {
            "id": "st_006", "name": "ZES Muratpaşa Şirinyalı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.7381, "latitude": 36.8601,
            "address": "Örnek Sokak No: 97", "city": "Antalya", "access_type": "restricted",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-11T07:30:00Z",
            "rating": { "average": 3.5, "count": 21, "distribution": {"1": 0, "2": 0, "3": 11, "4": 10, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 300 } ] }
            ]
          },
          {
            "id": "st_007", "name": "Eşarj Muratpaşa Meltem",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 30.6735, "latitude": 36.8862,
            "address": "Örnek Sokak No: 99", "city": "Antalya", "access_type": "restricted",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-11T07:30:00Z",
            "rating": { "average": 4.5, "count": 13, "distribution": {"1": 0, "2": 0, "3": 0, "4": 7, "5": 6} },
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          },
          {
            "id": "st_008", "name": "Shell Recharge Muratpaşa Memerli",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 30.728, "latitude": 36.8778,
            "address": "Örnek Sokak No: 1", "city": "Antalya", "access_type": "unknown",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-05T07:30:00Z",
            "rating": { "average": 3.0, "count": 10, "distribution": {"1": 0, "2": 0, "3": 10, "4": 0, "5": 0} },
            "evses": [
              { "status": "out_of_service", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] }
            ]
          },
          {
            "id": "st_009", "name": "Trugo Muratpaşa Gebizli",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.7344, "latitude": 36.8935,
            "address": "Örnek Sokak No: 148", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z",
            "rating": { "average": 4.7, "count": 10, "distribution": {"1": 0, "2": 0, "3": 0, "4": 3, "5": 7} },
            "evses": [
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] }
            ]
          },
          {
            "id": "st_010", "name": "ZES Muratpaşa Yeşilbahçe",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.7189, "latitude": 36.8817,
            "address": "Örnek Sokak No: 58", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 3.9, "count": 26, "distribution": {"1": 0, "2": 0, "3": 3, "4": 23, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] }
            ]
          },
          {
            "id": "st_011", "name": "Eşarj Muratpaşa Kızılarık",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 30.752, "latitude": 36.8999,
            "address": "Örnek Sokak No: 150", "city": "Antalya", "access_type": "unknown",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-05T07:30:00Z",
            "rating": { "average": 4.8, "count": 47, "distribution": {"1": 0, "2": 0, "3": 0, "4": 9, "5": 38} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          },
          {
            "id": "st_012", "name": "Voltrun Muratpaşa Ermenek",
            "network_id": "4e0c7a10-0000-4000-8000-000000000005", "longitude": 30.7183, "latitude": 36.9035,
            "address": "Ermenek Mahallesi, 2540. Sokak No: 3, Muratpaşa",
            "city": "Antalya", "access_type": "restricted",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 4.2, "count": 5, "distribution": {"1": 0, "2": 0, "3": 0, "4": 4, "5": 1} },
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] }
            ]
          },
          {
            "id": "st_013", "name": "Trugo Muratpaşa Lara Plajı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.812, "latitude": 36.854,
            "address": "Örnek Sokak No: 21", "city": "Antalya", "access_type": "unknown",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-10T07:30:00Z",
            "rating": { "average": 5.0, "count": 13, "distribution": {"1": 0, "2": 0, "3": 0, "4": 0, "5": 13} },
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_014", "name": "ZES Muratpaşa Çağlayan",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.7795, "latitude": 36.851,
            "address": "Örnek Sokak No: 31", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-10T07:30:00Z",
            "rating": { "average": 3.3, "count": 37, "distribution": {"1": 0, "2": 0, "3": 26, "4": 11, "5": 0} },
            "evses": [
              { "status": "out_of_service", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_015", "name": "Shell Recharge Kepez Varsak",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 30.7287, "latitude": 36.981,
            "address": "Örnek Sokak No: 90", "city": "Antalya", "access_type": "unknown",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 4.5, "count": 8, "distribution": {"1": 0, "2": 0, "3": 0, "4": 4, "5": 4} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          },
          {
            "id": "st_016", "name": "Trugo Kepez Altınova",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.806, "latitude": 36.944,
            "address": "Örnek Sokak No: 135", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-06T07:30:00Z",
            "rating": { "average": 4.3, "count": 53, "distribution": {"1": 0, "2": 0, "3": 0, "4": 37, "5": 16} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_017", "name": "ZES Kepez Gazi Bulvarı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.7172, "latitude": 36.9338,
            "address": "Örnek Sokak No: 79", "city": "Antalya", "access_type": "unknown",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 4.3, "count": 14, "distribution": {"1": 0, "2": 0, "3": 0, "4": 10, "5": 4} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] }
            ]
          },
          {
            "id": "st_018", "name": "Eşarj Kepez Göksu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 30.6795, "latitude": 36.9273,
            "address": "Örnek Sokak No: 135", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-09T07:30:00Z",
            "rating": { "average": 3.4, "count": 24, "distribution": {"1": 0, "2": 0, "3": 14, "4": 10, "5": 0} },
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] }
            ]
          },
          {
            "id": "st_019", "name": "Shell Recharge Kepez Erenköy",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 30.7015, "latitude": 36.9152,
            "address": "Örnek Sokak No: 13", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": null,
            "last_verified_at": "2026-12-11T07:30:00Z",
            "rating": { "average": 3.8, "count": 57, "distribution": {"1": 0, "2": 0, "3": 11, "4": 46, "5": 0} },
            "evses": [
              { "status": "out_of_service", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          }
        ]
        """
}
#endif
