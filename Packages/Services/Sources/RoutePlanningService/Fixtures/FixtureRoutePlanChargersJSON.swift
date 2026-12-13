// Geçici veri (K-23, K-26): backend hazır olana kadar plan bu dosyadaki şarj adaylarıyla üretilir; backend
// bağlanınca dosya silinir. JSON, K-23 ek notu gereği kaynak dosyası değil dizge sabitidir.
//
// İstasyonlar istasyon fixture'ındaki kayıtlardır (`StationService/Fixtures`, `st_050`–`st_062`): kimlik, ad, ağ,
// konum ve müsaitlik özetle; güç, soket sayıları, olanaklar ve puan detayla aynıdır. Tutarlılığı
// `RoutePlanFixtureTests` denetler. `routes`, hazır rotaların (`FixtureRouteGeometryJSON`) hangi istasyonlardan
// geçtiğini, enerji katsayısını (yokuşlu iç yol daha çok harcar), yol uzunluğu katsayısını (çizgi kaba bir taslak
// olduğundan gerçek yoldan kısadır) ve ortalama hızı (iç yol otoyol, kıyı yolu yavaş) verir. `alternativeRouteIds`,
// ara duraksız istekte ikinci alternatif olarak denenen hazır rotalardır. Yol kenarı kayıtları (`st_063`–`st_089`)
// `FixtureRoadsideChargersJSON`'dadır. Değerler ÖRNEKTİR.
#if DEBUG
extension FixtureRoutePlanBackend {
    static let chargersJSON = """
        {
          "routes": [
            {
              "routeId": "antalya-karaman-gaziantep", "energyFactor": 1.0, "lengthFactor": 1.45, "averageSpeedKmh": 82,
              "chargers": ["st_062", "st_050", "st_051", "st_061", "st_052", "st_053", "st_054", "st_056", "st_055"],
              "alternativeRouteIds": []
            },
            {
              "routeId": "antalya-gaziantep-coast", "energyFactor": 0.9, "lengthFactor": 1.45, "averageSpeedKmh": 74,
              "chargers": ["st_062", "st_050", "st_057", "st_058", "st_059", "st_060", "st_054", "st_056", "st_055"],
              "alternativeRouteIds": ["antalya-karaman-gaziantep"]
            }
          ],
          "chargers": [
            {
              "station": {
                "id": "st_050", "name": "ZES Manavgat Otogar", "availability": "available",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "operator-zes" },
                "coordinate": { "latitude": 36.7870, "longitude": 31.4430 }
              },
              "chargerPowerKw": 180, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "restroom", "cafe"],
              "rating": { "average": 4.4, "count": 37 }
            },
            {
              "station": {
                "id": "st_051", "name": "Trugo Hadim Yayla Yolu", "availability": "partial",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000002", "name": "Trugo", "logo_url": "operator-togg"
                },
                "coordinate": { "latitude": 37.1890, "longitude": 32.2450 }
              },
              "chargerPowerKw": 120, "availableCount": 1, "totalCount": 2,
              "amenities": ["restroom"],
              "rating": null
            },
            {
              "station": {
                "id": "st_052", "name": "Shell Recharge Ereğli Konya Yolu", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000003", "name": "Shell Recharge", "logo_url": "operator-shell"
                },
                "coordinate": { "latitude": 37.5130, "longitude": 34.0470 }
              },
              "chargerPowerKw": 300, "availableCount": 6, "totalCount": 6,
              "amenities": ["food", "cafe", "restroom", "shopping", "wifi"],
              "rating": { "average": 4.6, "count": 112 }
            },
            {
              "station": {
                "id": "st_053", "name": "ZES Pozantı Otoyol Tesisi", "availability": "partial",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "operator-zes" },
                "coordinate": { "latitude": 37.4280, "longitude": 34.8730 }
              },
              "chargerPowerKw": 180, "availableCount": 2, "totalCount": 4,
              "amenities": ["food", "restroom", "cafe", "parking"],
              "rating": { "average": 4.1, "count": 58 }
            },
            {
              "station": {
                "id": "st_054", "name": "Trugo Adana Kuzey Çevre Yolu", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000002", "name": "Trugo", "logo_url": "operator-togg"
                },
                "coordinate": { "latitude": 37.0000, "longitude": 35.3210 }
              },
              "chargerPowerKw": 160, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "shopping", "wifi"],
              "rating": { "average": 4.5, "count": 89 }
            },
            {
              "station": {
                "id": "st_055", "name": "Eşarj Osmaniye Toprakkale", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000004", "name": "Eşarj", "logo_url": "operator-esarj"
                },
                "coordinate": { "latitude": 37.0740, "longitude": 36.2470 }
              },
              "chargerPowerKw": 120, "availableCount": 3, "totalCount": 3,
              "amenities": ["restroom", "parking"],
              "rating": { "average": 3.8, "count": 14 }
            },
            {
              "station": {
                "id": "st_056", "name": "Voltrun Ceyhan Otoyol", "availability": "unknown",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000005", "name": "Voltrun", "logo_url": null },
                "coordinate": { "latitude": 37.0280, "longitude": 35.8130 }
              },
              "chargerPowerKw": 60, "availableCount": null, "totalCount": 2,
              "amenities": ["parking"],
              "rating": null
            },
            {
              "station": {
                "id": "st_057", "name": "ZES Alanya Kestel", "availability": "partial",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "operator-zes" },
                "coordinate": { "latitude": 36.5440, "longitude": 31.9990 }
              },
              "chargerPowerKw": 120, "availableCount": 3, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom", "wifi"],
              "rating": { "average": 4.2, "count": 46 }
            },
            {
              "station": {
                "id": "st_058", "name": "Trugo Anamur İskele", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000002", "name": "Trugo", "logo_url": "operator-togg"
                },
                "coordinate": { "latitude": 36.0750, "longitude": 32.8370 }
              },
              "chargerPowerKw": 160, "availableCount": 2, "totalCount": 2,
              "amenities": ["cafe", "parking"],
              "rating": { "average": 4.7, "count": 21 }
            },
            {
              "station": {
                "id": "st_059", "name": "Shell Recharge Silifke Taşucu", "availability": "unavailable",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000003", "name": "Shell Recharge", "logo_url": "operator-shell"
                },
                "coordinate": { "latitude": 36.3770, "longitude": 33.9340 }
              },
              "chargerPowerKw": 150, "availableCount": 0, "totalCount": 2,
              "amenities": ["food", "restroom", "shopping"],
              "rating": { "average": 3.5, "count": 19 }
            },
            {
              "station": {
                "id": "st_060", "name": "Eşarj Mersin Mezitli", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000004", "name": "Eşarj", "logo_url": "operator-esarj"
                },
                "coordinate": { "latitude": 36.7500, "longitude": 34.5500 }
              },
              "chargerPowerKw": 180, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom", "shopping", "wifi"],
              "rating": { "average": 4.3, "count": 64 }
            },
            {
              "station": {
                "id": "st_061", "name": "Eşarj Karaman Larende", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000004", "name": "Eşarj", "logo_url": "operator-esarj"
                },
                "coordinate": { "latitude": 37.1700, "longitude": 33.1000 }
              },
              "chargerPowerKw": 150, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom"],
              "rating": { "average": 4.0, "count": 23 }
            },
            {
              "station": {
                "id": "st_062", "name": "ZES Aksu Doğu Çıkışı", "availability": "available",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "operator-zes" },
                "coordinate": { "latitude": 36.9450, "longitude": 30.9500 }
              },
              "chargerPowerKw": 180, "availableCount": 4, "totalCount": 4,
              "amenities": ["cafe", "restroom"],
              "rating": { "average": 4.4, "count": 31 }
            }
          ]
        }
        """
}
#endif
