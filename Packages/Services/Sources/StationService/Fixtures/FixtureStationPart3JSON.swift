// Debug fixture'ı (K-23, K-26): `-onsarjBackend fixture` kipinde (UI testleri) istasyonlar bu dosyalardan gelir.
// JSON, K-23 ek notu gereği kaynak dosyası değil dizge sabitidir. Adlar, adresler, koordinatlar, üniteler ve puanlar
// ÖRNEKTİR; gerçek istasyonlarla ilgisi yoktur, gerçeklik iddiası taşımaz.
//
// Biçim sözleşmedeki `StationDetail`'dir (`Docs/Backend/onsarj-api.json`). Özetin türetilen alanlarını (`network_name`,
// `network_logo_url`, `max_power_kw`, `connector_types`, `evse_count`, `status`) ve ünite/konnektör kimliklerini
// `FixtureStationBackend` kayıttan üretir. `st_042`–`st_062`.
#if DEBUG
extension FixtureStationRecords {
    static let part3 = """
        [
          {
            "id": "st_042", "name": "Trugo İstanbul Levent",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 29.0108, "latitude": 41.0812,
            "address": "Örnek Sokak No: 63", "city": "İstanbul", "access_type": "unknown",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-11T07:30:00Z", "rating": null,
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
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] }
            ]
          },
          {
            "id": "st_043", "name": "Shell Recharge İstanbul Ataşehir",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 29.1244, "latitude": 40.9923,
            "address": "Örnek Sokak No: 7", "city": "İstanbul", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-05T07:30:00Z", "rating": null,
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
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
            "id": "st_044", "name": "Eşarj İstanbul Bakırköy Sahil",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 28.8708, "latitude": 40.9762,
            "address": "Örnek Sokak No: 55", "city": "İstanbul", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-06T07:30:00Z",
            "rating": { "average": 5.0, "count": 44, "distribution": {"1": 0, "2": 0, "3": 0, "4": 0, "5": 44} },
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          },
          {
            "id": "st_045", "name": "Voltrun İstanbul Maslak",
            "network_id": "4e0c7a10-0000-4000-8000-000000000005", "longitude": 29.0201, "latitude": 41.1086,
            "address": "Örnek Sokak No: 81", "city": "İstanbul", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z", "rating": null,
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] }
            ]
          },
          {
            "id": "st_046", "name": "Trugo Ankara Çankaya Kızılay",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 32.8541, "latitude": 39.9208,
            "address": "Örnek Sokak No: 79", "city": "Ankara", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-11T07:30:00Z", "rating": null,
            "evses": [
              { "status": "out_of_service", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_047", "name": "ZES Ankara Çukurambar",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 32.8102, "latitude": 39.9037,
            "address": "Örnek Sokak No: 38", "city": "Ankara", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 4.4, "count": 3, "distribution": {"1": 0, "2": 0, "3": 0, "4": 2, "5": 1} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_048", "name": "Eşarj Ankara Ümitköy",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 32.7086, "latitude": 39.8946,
            "address": "Örnek Sokak No: 29", "city": "Ankara", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-08T07:30:00Z",
            "rating": { "average": 3.0, "count": 12, "distribution": {"1": 0, "2": 0, "3": 12, "4": 0, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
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
            "id": "st_049", "name": "Shell Recharge Ankara Eskişehir Yolu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 32.7608, "latitude": 39.9093,
            "address": "Örnek Sokak No: 14", "city": "Ankara", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-05T07:30:00Z", "rating": null,
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_050", "name": "ZES Manavgat Otogar",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 31.443, "latitude": 36.787,
            "address": "Manavgat Otogarı Karşısı, D400, Manavgat", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z",
            "rating": { "average": 4.4, "count": 37, "distribution": {"1": 0, "2": 0, "3": 0, "4": 22, "5": 15} },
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
            "id": "st_051", "name": "Trugo Hadim Yayla Yolu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 32.245, "latitude": 37.189,
            "address": "Konya-Antalya Yolu Üzeri, Hadim", "city": "Konya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-10T07:30:00Z", "rating": null,
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_052", "name": "Shell Recharge Ereğli Konya Yolu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 34.047, "latitude": 37.513,
            "address": "Konya Yolu 4. km, Ereğli", "city": "Konya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-11T07:30:00Z",
            "rating": { "average": 4.6, "count": 112, "distribution": {"1": 0, "2": 0, "3": 0, "4": 45, "5": 67} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] }
            ]
          },
          {
            "id": "st_053", "name": "ZES Pozantı Otoyol Tesisi",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 34.873, "latitude": 37.428,
            "address": "O-21 Pozantı Dinlenme Tesisi, Pozantı", "city": "Adana", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-08T07:30:00Z",
            "rating": { "average": 4.1, "count": 58, "distribution": {"1": 0, "2": 0, "3": 0, "4": 52, "5": 6} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] }
            ]
          },
          {
            "id": "st_054", "name": "Trugo Adana Kuzey Çevre Yolu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 35.321, "latitude": 37.0,
            "address": "Kuzey Çevre Yolu, Sarıçam", "city": "Adana", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-11T07:30:00Z",
            "rating": { "average": 4.5, "count": 89, "distribution": {"1": 0, "2": 0, "3": 0, "4": 45, "5": 44} },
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
            "id": "st_055", "name": "Eşarj Osmaniye Toprakkale",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 36.247, "latitude": 37.074,
            "address": "TEM Otoyolu Toprakkale Kavşağı, Toprakkale", "city": "Osmaniye", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 3.8, "count": 14, "distribution": {"1": 0, "2": 0, "3": 3, "4": 11, "5": 0} },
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
            "id": "st_056", "name": "Voltrun Ceyhan Otoyol",
            "network_id": "4e0c7a10-0000-4000-8000-000000000005", "longitude": 35.813, "latitude": 37.028,
            "address": "Ceyhan Gişeleri Yanı, Ceyhan", "city": "Adana", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-08T07:30:00Z", "rating": null,
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_057", "name": "ZES Alanya Kestel",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 31.999, "latitude": 36.544,
            "address": "Kestel Mahallesi, D400, Alanya", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-08T07:30:00Z",
            "rating": { "average": 4.2, "count": 46, "distribution": {"1": 0, "2": 0, "3": 0, "4": 37, "5": 9} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_058", "name": "Trugo Anamur İskele",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 32.837, "latitude": 36.075,
            "address": "İskele Mahallesi, Anamur", "city": "Mersin", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 4.7, "count": 21, "distribution": {"1": 0, "2": 0, "3": 0, "4": 6, "5": 15} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 160 } ] }
            ]
          },
          {
            "id": "st_059", "name": "Shell Recharge Silifke Taşucu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 33.934, "latitude": 36.377,
            "address": "Taşucu Yolu, Silifke", "city": "Mersin", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 3.5, "count": 19, "distribution": {"1": 0, "2": 0, "3": 9, "4": 10, "5": 0} },
            "evses": [
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 150 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 150 } ] }
            ]
          },
          {
            "id": "st_060", "name": "Eşarj Mersin Mezitli",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 34.55, "latitude": 36.75,
            "address": "GMK Bulvarı, Mezitli", "city": "Mersin", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": null,
            "last_verified_at": "2026-12-05T07:30:00Z",
            "rating": { "average": 4.3, "count": 64, "distribution": {"1": 0, "2": 0, "3": 0, "4": 45, "5": 19} },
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
            "id": "st_061", "name": "Eşarj Karaman Larende",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 33.1, "latitude": 37.17,
            "address": "Larende Mahallesi, Konya Yolu, Merkez", "city": "Karaman", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-05T07:30:00Z",
            "rating": { "average": 4.0, "count": 23, "distribution": {"1": 0, "2": 0, "3": 0, "4": 23, "5": 0} },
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
            "id": "st_062", "name": "ZES Aksu Doğu Çıkışı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.95, "latitude": 36.945,
            "address": "D400 Karayolu, Aksu", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 4.4, "count": 31, "distribution": {"1": 0, "2": 0, "3": 0, "4": 19, "5": 12} },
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
