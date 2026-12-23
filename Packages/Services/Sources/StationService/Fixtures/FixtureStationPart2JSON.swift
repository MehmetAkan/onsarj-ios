// Debug fixture'ı (K-23, K-26): `-onsarjBackend fixture` kipinde (UI testleri) istasyonlar bu dosyalardan gelir.
// JSON, K-23 ek notu gereği kaynak dosyası değil dizge sabitidir. Adlar, adresler, koordinatlar, üniteler ve puanlar
// ÖRNEKTİR; gerçek istasyonlarla ilgisi yoktur, gerçeklik iddiası taşımaz.
//
// Biçim sözleşmedeki `StationDetail`'dir (`Docs/Backend/onsarj-api.json`). Özetin türetilen alanlarını (`network_name`,
// `network_logo_url`, `max_power_kw`, `connector_types`, `evse_count`, `status`) ve ünite/konnektör kimliklerini
// `FixtureStationBackend` kayıttan üretir. `st_020`–`st_041`.
#if DEBUG
extension FixtureStationRecords {
    static let part2 = """
        [
          {
            "id": "st_020", "name": "Trugo Kepez Sanayi",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.7389, "latitude": 36.9221,
            "address": "Örnek Sokak No: 137", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-05T07:30:00Z",
            "rating": { "average": 4.1, "count": 28, "distribution": {"1": 0, "2": 0, "3": 0, "4": 25, "5": 3} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] }
            ]
          },
          {
            "id": "st_021", "name": "ZES Kepez Habibler",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.6988, "latitude": 36.9681,
            "address": "Örnek Sokak No: 66", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-08T07:30:00Z",
            "rating": { "average": 4.6, "count": 34, "distribution": {"1": 0, "2": 0, "3": 0, "4": 14, "5": 20} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "reserved", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_022", "name": "Eşarj Kepez Kültür",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 30.6914, "latitude": 36.9395,
            "address": "Örnek Sokak No: 9", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-11T07:30:00Z", "rating": null,
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_023", "name": "Voltrun Kepez Fabrikalar",
            "network_id": "4e0c7a10-0000-4000-8000-000000000005", "longitude": 30.6847, "latitude": 36.9122,
            "address": "Örnek Sokak No: 124", "city": "Antalya", "access_type": "restricted",
            "operator_name": null, "green_energy": null, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-11T07:30:00Z",
            "rating": { "average": 3.2, "count": 34, "distribution": {"1": 0, "2": 0, "3": 27, "4": 7, "5": 0} },
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] }
            ]
          },
          {
            "id": "st_024", "name": "Shell Recharge Kepez Duraliler",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 30.7432, "latitude": 36.9535,
            "address": "Örnek Sokak No: 102", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z",
            "rating": { "average": 3.5, "count": 51, "distribution": {"1": 0, "2": 0, "3": 25, "4": 26, "5": 0} },
            "evses": [
              { "status": "occupied", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_025", "name": "Trugo Kepez Düden Şelalesi",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.73, "latitude": 36.959,
            "address": "Örnek Sokak No: 130", "city": "Antalya", "access_type": "restricted",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-10T07:30:00Z",
            "rating": { "average": 4.7, "count": 50, "distribution": {"1": 0, "2": 0, "3": 0, "4": 15, "5": 35} },
            "evses": [
              { "status": "out_of_service", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_026", "name": "ZES Konyaaltı Sahil",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.6371, "latitude": 36.8636,
            "address": "Örnek Sokak No: 128", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-11T07:30:00Z",
            "rating": { "average": 3.9, "count": 43, "distribution": {"1": 0, "2": 0, "3": 4, "4": 39, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          },
          {
            "id": "st_027", "name": "Eşarj Konyaaltı Liman",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 30.6087, "latitude": 36.8355,
            "address": "Örnek Sokak No: 124", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-11T07:30:00Z",
            "rating": { "average": 4.6, "count": 41, "distribution": {"1": 0, "2": 0, "3": 0, "4": 16, "5": 25} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 180 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 180 } ] }
            ]
          },
          {
            "id": "st_028", "name": "Trugo Konyaaltı Hurma",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.6061, "latitude": 36.8487,
            "address": "Örnek Sokak No: 32", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": null,
            "last_verified_at": "2026-12-08T07:30:00Z",
            "rating": { "average": 4.5, "count": 17, "distribution": {"1": 0, "2": 0, "3": 0, "4": 9, "5": 8} },
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          },
          {
            "id": "st_029", "name": "Shell Recharge Konyaaltı Sarısu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 30.5948, "latitude": 36.8384,
            "address": "Örnek Sokak No: 23", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-08T07:30:00Z", "rating": null,
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_030", "name": "ZES Konyaaltı Uncalı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.6261, "latitude": 36.8826,
            "address": "Örnek Sokak No: 8", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 3.9, "count": 1, "distribution": {"1": 0, "2": 0, "3": 0, "4": 1, "5": 0} },
            "evses": [
              { "status": "out_of_service", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_031", "name": "Eşarj Konyaaltı Arapsuyu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 30.6378, "latitude": 36.8676,
            "address": "Örnek Sokak No: 55", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z",
            "rating": { "average": 3.9, "count": 2, "distribution": {"1": 0, "2": 0, "3": 0, "4": 2, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          },
          {
            "id": "st_032", "name": "Trugo Konyaaltı Altınkum",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.6522, "latitude": 36.8786,
            "address": "Örnek Sokak No: 32", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-07T07:30:00Z", "rating": null,
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] }
            ]
          },
          {
            "id": "st_033", "name": "Shell Recharge Konyaaltı Hurma Kavşağı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 30.6189, "latitude": 36.854,
            "address": "Örnek Sokak No: 89", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-06T07:30:00Z",
            "rating": { "average": 4.8, "count": 8, "distribution": {"1": 0, "2": 0, "3": 0, "4": 2, "5": 6} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_034", "name": "ZES Konyaaltı Gürsu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.661, "latitude": 36.873,
            "address": "Örnek Sokak No: 125", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-07T07:30:00Z",
            "rating": { "average": 3.8, "count": 25, "distribution": {"1": 0, "2": 0, "3": 5, "4": 20, "5": 0} },
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_035", "name": "Eşarj Konyaaltı Akdeniz Üniversitesi",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 30.6503, "latitude": 36.8968,
            "address": "Örnek Sokak No: 89", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 4.0, "count": 9, "distribution": {"1": 0, "2": 0, "3": 0, "4": 9, "5": 0} },
            "evses": [
              { "status": "occupied", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 300 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "nacs", "current_type": "dc", "max_power_kw": 300 } ] }
            ]
          },
          {
            "id": "st_036", "name": "Trugo Konyaaltı Çakırlar",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.5605, "latitude": 36.902,
            "address": "Örnek Sokak No: 72", "city": "Antalya", "access_type": "unknown",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-09T07:30:00Z",
            "rating": { "average": 4.2, "count": 35, "distribution": {"1": 0, "2": 0, "3": 0, "4": 28, "5": 7} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 22 } ] }
            ]
          },
          {
            "id": "st_037", "name": "Shell Recharge Havalimanı Dış Hatlar",
            "network_id": "4e0c7a10-0000-4000-8000-000000000003", "longitude": 30.8016, "latitude": 36.9076,
            "address": "Örnek Sokak No: 14", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": "2026-12-11T07:30:00Z",
            "rating": { "average": 4.0, "count": 30, "distribution": {"1": 0, "2": 0, "3": 0, "4": 30, "5": 0} },
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 60 } ] }
            ]
          },
          {
            "id": "st_038", "name": "ZES Aksu Kundu",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 30.8668, "latitude": 36.8662,
            "address": "Örnek Sokak No: 17", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": "Veri: Örnek Açık Veri Kaynağı",
            "last_verified_at": "2026-12-05T07:30:00Z", "rating": null,
            "evses": [
              { "status": "available", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_039", "name": "Eşarj Aksu Pınarlı",
            "network_id": "4e0c7a10-0000-4000-8000-000000000004", "longitude": 30.8378, "latitude": 36.9367,
            "address": "Örnek Sokak No: 12", "city": "Antalya", "access_type": "public",
            "operator_name": null, "green_energy": null, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 3.9, "count": 30, "distribution": {"1": 0, "2": 0, "3": 3, "4": 27, "5": 0} },
            "evses": [
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] },
              { "status": "unknown", "connectors": [
                { "connector_type": "ccs2", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_040", "name": "Trugo Döşemealtı Yağca",
            "network_id": "4e0c7a10-0000-4000-8000-000000000002", "longitude": 30.607, "latitude": 37.0245,
            "address": "Örnek Sokak No: 97", "city": "Antalya", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": true, "attribution": null,
            "last_verified_at": "2026-12-11T07:30:00Z", "rating": null,
            "evses": [
              { "status": "out_of_service", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 120 } ] }
            ]
          },
          {
            "id": "st_041", "name": "ZES İstanbul Kadıköy Rıhtım",
            "network_id": "4e0c7a10-0000-4000-8000-000000000001", "longitude": 29.0234, "latitude": 40.9918,
            "address": "Örnek Sokak No: 146", "city": "İstanbul", "access_type": "public",
            "operator_name": "Örnek Enerji A.Ş.", "green_energy": false, "attribution": null,
            "last_verified_at": null,
            "rating": { "average": 3.1, "count": 46, "distribution": {"1": 0, "2": 0, "3": 41, "4": 5, "5": 0} },
            "evses": [
              { "status": "out_of_service", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "out_of_service", "connectors": [
                { "connector_type": "chademo", "current_type": "dc", "max_power_kw": 60 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] },
              { "status": "occupied", "connectors": [
                { "connector_type": "type2", "current_type": "ac", "max_power_kw": 11 } ] }
            ]
          }
        ]
        """
}
#endif
