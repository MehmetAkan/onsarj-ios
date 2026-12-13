// Debug fixture'ı (K-23, K-26): `-onsarjBackend fixture` kipinde (UI testleri) istasyonlar bu dosyalardan gelir.
// JSON, K-23 ek notu gereği kaynak dosyası değil dizge sabitidir. Adlar, adresler, koordinatlar, üniteler ve puanlar
// ÖRNEKTİR; gerçek istasyonlarla ilgisi yoktur, gerçeklik iddiası taşımaz.
//
// Biçim sözleşmedeki `StationDetail`'dir (`Docs/Backend/onsarj-api.json`). Özetin türetilen alanlarını (`network_name`,
// `network_logo_url`, `max_power_kw`, `connector_types`, `evse_count`, `status`) ve ünite/konnektör kimliklerini
// `FixtureStationBackend` kayıttan üretir. `st_063`–`st_084`.
#if DEBUG
extension FixtureStationRecords {
    static let part4 = """
        [
          {
            "id": "st_063", "name": "Trugo Aksu Kundu Kavşağı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.88, "latitude": 36.935,
            "address": "D400 Kundu Kavşağı, Aksu", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 4.3, "count": 28, "distribution": {"1": 0, "2": 0, "3": 0, "4": 20, "5": 8} },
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
            "id": "st_064", "name": "Eşarj Serik Belek Kavşağı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 31.07, "latitude": 36.915,
            "address": "Belek Kavşağı, D400, Serik", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": null,
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 4.0, "count": 12, "distribution": {"1": 0, "2": 0, "3": 0, "4": 12, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_065", "name": "Shell Recharge Serik D400",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 31.16, "latitude": 36.9,
            "address": "D400 Karayolu, Serik", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-08T07:30:00Z",
            "rating": { "average": 4.5, "count": 41, "distribution": {"1": 0, "2": 0, "3": 0, "4": 21, "5": 20} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] }
            ]
          },
          {
            "id": "st_066", "name": "Voltrun Manavgat Side Yolu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000005", "longitude": 31.39, "latitude": 36.8,
            "address": "Side Yolu Ayrımı, Manavgat", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-10T07:30:00Z", "rating": null,
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_067", "name": "ZES Akseki Yol Üstü",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 31.75, "latitude": 37.03,
            "address": "D695 Karayolu, Akseki", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-08T07:30:00Z",
            "rating": { "average": 4.1, "count": 9, "distribution": {"1": 0, "2": 0, "3": 0, "4": 8, "5": 1} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_068", "name": "Eşarj Bozkır Çıkışı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 32.08, "latitude": 37.15,
            "address": "Konya Yolu Çıkışı, Bozkır", "city": "Konya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": null,
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 3.9, "count": 7, "distribution": {"1": 0, "2": 0, "3": 1, "4": 6, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_069", "name": "Trugo Hadim Kavşağı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 32.47, "latitude": 37.17,
            "address": "Hadim Kavşağı, Hadim", "city": "Konya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 4.2, "count": 6, "distribution": {"1": 0, "2": 0, "3": 0, "4": 5, "5": 1} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] }
            ]
          },
          {
            "id": "st_070", "name": "Shell Recharge Taşkent Yolu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 32.78, "latitude": 37.15,
            "address": "Taşkent Yolu Ayrımı, Karaman", "city": null, "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-08T07:30:00Z",
            "rating": { "average": 4.4, "count": 15, "distribution": {"1": 0, "2": 0, "3": 0, "4": 9, "5": 6} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 150 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 150 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 150 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 150 } ] }
            ]
          },
          {
            "id": "st_071", "name": "ZES Karaman Organize Sanayi",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 33.3, "latitude": 37.21,
            "address": "Organize Sanayi Bölgesi, Merkez", "city": "Karaman", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z",
            "rating": { "average": 4.2, "count": 19, "distribution": {"1": 0, "2": 0, "3": 0, "4": 15, "5": 4} },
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
          },
          {
            "id": "st_072", "name": "Eşarj Ayrancı Kavşağı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 33.66, "latitude": 37.36,
            "address": "Ayrancı Kavşağı, Ayrancı", "city": "Karaman", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": null,
            "last_verified_at": "2026-12-06T07:30:00Z",
            "rating": { "average": 3.8, "count": 5, "distribution": {"1": 0, "2": 0, "3": 1, "4": 4, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_073", "name": "Trugo Ereğli Batı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 33.93, "latitude": 37.48,
            "address": "Karaman Yolu, Ereğli", "city": "Konya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": null,
            "rating": { "average": 4.3, "count": 22, "distribution": {"1": 0, "2": 0, "3": 0, "4": 15, "5": 7} },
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
            "id": "st_074", "name": "ZES Ulukışla Otoyol",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 34.46, "latitude": 37.55,
            "address": "Otoyol Tesisi, Ulukışla", "city": "Niğde", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 4.6, "count": 48, "distribution": {"1": 0, "2": 0, "3": 0, "4": 19, "5": 29} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] }
            ]
          },
          {
            "id": "st_075", "name": "Voltrun Çiftehan Kaplıca Yolu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000005", "longitude": 34.72, "latitude": 37.5,
            "address": "Kaplıca Yolu, Çiftehan, Ulukışla", "city": "Niğde", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z", "rating": null,
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_076", "name": "Shell Recharge Tarsus Kuzey",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 35.01, "latitude": 37.17,
            "address": "Otoyol Tesisi, Tarsus", "city": "Mersin", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-11T07:30:00Z",
            "rating": { "average": 4.7, "count": 63, "distribution": {"1": 0, "2": 0, "3": 0, "4": 19, "5": 44} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] }
            ]
          },
          {
            "id": "st_077", "name": "Eşarj Adana Yakapınar",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 35.62, "latitude": 37.01,
            "address": "Yakapınar Kavşağı, Yüreğir", "city": "Adana", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-06T07:30:00Z",
            "rating": { "average": 4.0, "count": 11, "distribution": {"1": 0, "2": 0, "3": 0, "4": 11, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_078", "name": "ZES Ceyhan Doğu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 35.95, "latitude": 37.04,
            "address": "Ceyhan Doğu Gişeleri, Ceyhan", "city": "Adana", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z",
            "rating": { "average": 4.1, "count": 14, "distribution": {"1": 0, "2": 0, "3": 0, "4": 13, "5": 1} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] }
            ]
          },
          {
            "id": "st_079", "name": "Trugo Osmaniye Merkez",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 36.2, "latitude": 37.08,
            "address": "Atatürk Caddesi, Merkez", "city": "Osmaniye", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-08T07:30:00Z",
            "rating": { "average": 4.4, "count": 26, "distribution": {"1": 0, "2": 0, "3": 0, "4": 16, "5": 10} },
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
            "id": "st_080", "name": "Shell Recharge Bahçe Otoyol",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 36.55, "latitude": 37.19,
            "address": "Otoyol Tesisi, Bahçe", "city": "Osmaniye", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 4.5, "count": 33, "distribution": {"1": 0, "2": 0, "3": 0, "4": 17, "5": 16} },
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
          },
          {
            "id": "st_081", "name": "Eşarj Nurdağı Kavşağı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 36.76, "latitude": 37.17,
            "address": "Nurdağı Kavşağı, Nurdağı", "city": "Gaziantep", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-06T07:30:00Z",
            "rating": { "average": 3.9, "count": 8, "distribution": {"1": 0, "2": 0, "3": 1, "4": 7, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_082", "name": "Trugo Alanya Okurcalar",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 31.7, "latitude": 36.66,
            "address": "D400 Karayolu, Okurcalar, Alanya", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 4.2, "count": 17, "distribution": {"1": 0, "2": 0, "3": 0, "4": 14, "5": 3} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] }
            ]
          },
          {
            "id": "st_083", "name": "Eşarj Alanya Mahmutlar",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 32.1, "latitude": 36.49,
            "address": "Barbaros Caddesi, Mahmutlar, Alanya", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 4.1, "count": 21, "distribution": {"1": 0, "2": 0, "3": 0, "4": 19, "5": 2} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_084", "name": "ZES Gazipaşa Havalimanı Yolu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 32.32, "latitude": 36.27,
            "address": "Havalimanı Yolu, Gazipaşa", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 4.0, "count": 10, "distribution": {"1": 0, "2": 0, "3": 0, "4": 10, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          }
        ]
        """
}
#endif
