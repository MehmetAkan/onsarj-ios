// Geçici veri (K-23, K-26): backend hazır olana kadar gelir; backend bağlanınca dosya silinir. JSON, K-23 ek notu
// gereği kaynak dosyası değil dizge sabitidir. Ad ve koordinatlar ÖRNEKTİR; gerçeklik iddiası taşımaz.
//
// Durak alternatifi kayıtları (`st_063`–`st_089`): planlayıcı bunları kendiliğinden seçmez; rotaya 30 km'den
// yakınsa yalnızca durak alternatifi olur. `chargersJSON`'daki kayıtlara eklenir.
#if DEBUG
extension FixtureRoutePlanBackend {
    static let roadsideChargersJSON = """
        {
          "chargers": [
            {
              "station": {
                "id": "st_063", "name": "Trugo Aksu Kundu Kavşağı", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000002", "name": "Trugo", "logo_url": "operator-togg"
                },
                "coordinate": { "latitude": 36.9350, "longitude": 30.8800 }
              },
              "chargerPowerKw": 160, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom"],
              "rating": { "average": 4.3, "count": 28 }
            },
            {
              "station": {
                "id": "st_064", "name": "Eşarj Serik Belek Kavşağı", "availability": "partial",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000004", "name": "Eşarj", "logo_url": "operator-esarj"
                },
                "coordinate": { "latitude": 36.9150, "longitude": 31.0700 }
              },
              "chargerPowerKw": 120, "availableCount": 2, "totalCount": 4,
              "amenities": ["restroom", "parking"],
              "rating": { "average": 4.0, "count": 12 }
            },
            {
              "station": {
                "id": "st_065", "name": "Shell Recharge Serik D400", "availability": "partial",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000003", "name": "Shell Recharge", "logo_url": "operator-shell"
                },
                "coordinate": { "latitude": 36.9000, "longitude": 31.1600 }
              },
              "chargerPowerKw": 180, "availableCount": 5, "totalCount": 6,
              "amenities": ["food", "cafe", "restroom", "shopping"],
              "rating": { "average": 4.5, "count": 41 }
            },
            {
              "station": {
                "id": "st_066", "name": "Voltrun Manavgat Side Yolu", "availability": "unknown",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000005", "name": "Voltrun", "logo_url": null },
                "coordinate": { "latitude": 36.8000, "longitude": 31.3900 }
              },
              "chargerPowerKw": 60, "availableCount": null, "totalCount": 2,
              "amenities": ["parking"],
              "rating": null
            },
            {
              "station": {
                "id": "st_067", "name": "ZES Akseki Yol Üstü", "availability": "available",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "operator-zes" },
                "coordinate": { "latitude": 37.0300, "longitude": 31.7500 }
              },
              "chargerPowerKw": 120, "availableCount": 2, "totalCount": 2,
              "amenities": ["cafe", "restroom"],
              "rating": { "average": 4.1, "count": 9 }
            },
            {
              "station": {
                "id": "st_068", "name": "Eşarj Bozkır Çıkışı", "availability": "partial",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000004", "name": "Eşarj", "logo_url": "operator-esarj"
                },
                "coordinate": { "latitude": 37.1500, "longitude": 32.0800 }
              },
              "chargerPowerKw": 120, "availableCount": 1, "totalCount": 3,
              "amenities": ["food", "restroom"],
              "rating": { "average": 3.9, "count": 7 }
            },
            {
              "station": {
                "id": "st_069", "name": "Trugo Hadim Kavşağı", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000002", "name": "Trugo", "logo_url": "operator-togg"
                },
                "coordinate": { "latitude": 37.1700, "longitude": 32.4700 }
              },
              "chargerPowerKw": 160, "availableCount": 2, "totalCount": 2,
              "amenities": ["cafe", "parking"],
              "rating": { "average": 4.2, "count": 6 }
            },
            {
              "station": {
                "id": "st_070", "name": "Shell Recharge Taşkent Yolu", "availability": "partial",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000003", "name": "Shell Recharge", "logo_url": "operator-shell"
                },
                "coordinate": { "latitude": 37.1500, "longitude": 32.7800 }
              },
              "chargerPowerKw": 150, "availableCount": 3, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom", "shopping"],
              "rating": { "average": 4.4, "count": 15 }
            },
            {
              "station": {
                "id": "st_071", "name": "ZES Karaman Organize Sanayi", "availability": "available",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "operator-zes" },
                "coordinate": { "latitude": 37.2100, "longitude": 33.3000 }
              },
              "chargerPowerKw": 180, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "restroom", "wifi"],
              "rating": { "average": 4.2, "count": 19 }
            },
            {
              "station": {
                "id": "st_072", "name": "Eşarj Ayrancı Kavşağı", "availability": "partial",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000004", "name": "Eşarj", "logo_url": "operator-esarj"
                },
                "coordinate": { "latitude": 37.3600, "longitude": 33.6600 }
              },
              "chargerPowerKw": 120, "availableCount": 1, "totalCount": 2,
              "amenities": ["restroom"],
              "rating": { "average": 3.8, "count": 5 }
            },
            {
              "station": {
                "id": "st_073", "name": "Trugo Ereğli Batı", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000002", "name": "Trugo", "logo_url": "operator-togg"
                },
                "coordinate": { "latitude": 37.4800, "longitude": 33.9300 }
              },
              "chargerPowerKw": 160, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom"],
              "rating": { "average": 4.3, "count": 22 }
            },
            {
              "station": {
                "id": "st_074", "name": "ZES Ulukışla Otoyol", "availability": "partial",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "operator-zes" },
                "coordinate": { "latitude": 37.5500, "longitude": 34.4600 }
              },
              "chargerPowerKw": 180, "availableCount": 3, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom", "parking", "wifi"],
              "rating": { "average": 4.6, "count": 48 }
            },
            {
              "station": {
                "id": "st_075", "name": "Voltrun Çiftehan Kaplıca Yolu", "availability": "unknown",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000005", "name": "Voltrun", "logo_url": null },
                "coordinate": { "latitude": 37.5000, "longitude": 34.7200 }
              },
              "chargerPowerKw": 60, "availableCount": null, "totalCount": 2,
              "amenities": ["parking"],
              "rating": null
            },
            {
              "station": {
                "id": "st_076", "name": "Shell Recharge Tarsus Kuzey", "availability": "partial",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000003", "name": "Shell Recharge", "logo_url": "operator-shell"
                },
                "coordinate": { "latitude": 37.1700, "longitude": 35.0100 }
              },
              "chargerPowerKw": 300, "availableCount": 4, "totalCount": 6,
              "amenities": ["food", "cafe", "restroom", "shopping", "wifi"],
              "rating": { "average": 4.7, "count": 63 }
            },
            {
              "station": {
                "id": "st_077", "name": "Eşarj Adana Yakapınar", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000004", "name": "Eşarj", "logo_url": "operator-esarj"
                },
                "coordinate": { "latitude": 37.0100, "longitude": 35.6200 }
              },
              "chargerPowerKw": 120, "availableCount": 3, "totalCount": 3,
              "amenities": ["food", "restroom"],
              "rating": { "average": 4.0, "count": 11 }
            },
            {
              "station": {
                "id": "st_078", "name": "ZES Ceyhan Doğu", "availability": "partial",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "operator-zes" },
                "coordinate": { "latitude": 37.0400, "longitude": 35.9500 }
              },
              "chargerPowerKw": 180, "availableCount": 2, "totalCount": 4,
              "amenities": ["cafe", "restroom"],
              "rating": { "average": 4.1, "count": 14 }
            },
            {
              "station": {
                "id": "st_079", "name": "Trugo Osmaniye Merkez", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000002", "name": "Trugo", "logo_url": "operator-togg"
                },
                "coordinate": { "latitude": 37.0800, "longitude": 36.2000 }
              },
              "chargerPowerKw": 160, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom", "wifi"],
              "rating": { "average": 4.4, "count": 26 }
            },
            {
              "station": {
                "id": "st_080", "name": "Shell Recharge Bahçe Otoyol", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000003", "name": "Shell Recharge", "logo_url": "operator-shell"
                },
                "coordinate": { "latitude": 37.1900, "longitude": 36.5500 }
              },
              "chargerPowerKw": 180, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom", "shopping"],
              "rating": { "average": 4.5, "count": 33 }
            },
            {
              "station": {
                "id": "st_081", "name": "Eşarj Nurdağı Kavşağı", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000004", "name": "Eşarj", "logo_url": "operator-esarj"
                },
                "coordinate": { "latitude": 37.1700, "longitude": 36.7600 }
              },
              "chargerPowerKw": 120, "availableCount": 2, "totalCount": 2,
              "amenities": ["restroom", "parking"],
              "rating": { "average": 3.9, "count": 8 }
            },
            {
              "station": {
                "id": "st_082", "name": "Trugo Alanya Okurcalar", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000002", "name": "Trugo", "logo_url": "operator-togg"
                },
                "coordinate": { "latitude": 36.6600, "longitude": 31.7000 }
              },
              "chargerPowerKw": 160, "availableCount": 2, "totalCount": 2,
              "amenities": ["food", "cafe"],
              "rating": { "average": 4.2, "count": 17 }
            },
            {
              "station": {
                "id": "st_083", "name": "Eşarj Alanya Mahmutlar", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000004", "name": "Eşarj", "logo_url": "operator-esarj"
                },
                "coordinate": { "latitude": 36.4900, "longitude": 32.1000 }
              },
              "chargerPowerKw": 120, "availableCount": 3, "totalCount": 3,
              "amenities": ["food", "restroom", "wifi"],
              "rating": { "average": 4.1, "count": 21 }
            },
            {
              "station": {
                "id": "st_084", "name": "ZES Gazipaşa Havalimanı Yolu", "availability": "partial",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "operator-zes" },
                "coordinate": { "latitude": 36.2700, "longitude": 32.3200 }
              },
              "chargerPowerKw": 120, "availableCount": 1, "totalCount": 2,
              "amenities": ["cafe", "restroom"],
              "rating": { "average": 4.0, "count": 10 }
            },
            {
              "station": {
                "id": "st_085", "name": "Shell Recharge Bozyazı Sahil", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000003", "name": "Shell Recharge", "logo_url": "operator-shell"
                },
                "coordinate": { "latitude": 36.1000, "longitude": 33.0000 }
              },
              "chargerPowerKw": 150, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom"],
              "rating": { "average": 4.3, "count": 18 }
            },
            {
              "station": {
                "id": "st_086", "name": "Voltrun Aydıncık Liman", "availability": "unknown",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000005", "name": "Voltrun", "logo_url": null },
                "coordinate": { "latitude": 36.1400, "longitude": 33.3200 }
              },
              "chargerPowerKw": 60, "availableCount": null, "totalCount": 2,
              "amenities": ["parking"],
              "rating": null
            },
            {
              "station": {
                "id": "st_087", "name": "Eşarj Silifke Atakent", "availability": "available",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000004", "name": "Eşarj", "logo_url": "operator-esarj"
                },
                "coordinate": { "latitude": 36.3100, "longitude": 33.8000 }
              },
              "chargerPowerKw": 120, "availableCount": 2, "totalCount": 2,
              "amenities": ["restroom"],
              "rating": { "average": 3.9, "count": 6 }
            },
            {
              "station": {
                "id": "st_088", "name": "Trugo Erdemli Sahil", "availability": "partial",
                "network": {
                  "id": "4e0c7a10-0000-4000-8000-000000000002", "name": "Trugo", "logo_url": "operator-togg"
                },
                "coordinate": { "latitude": 36.6000, "longitude": 34.3100 }
              },
              "chargerPowerKw": 160, "availableCount": 3, "totalCount": 4,
              "amenities": ["food", "cafe", "restroom"],
              "rating": { "average": 4.3, "count": 20 }
            },
            {
              "station": {
                "id": "st_089", "name": "ZES Mersin Tarsus Yolu", "availability": "available",
                "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "operator-zes" },
                "coordinate": { "latitude": 36.8700, "longitude": 34.7700 }
              },
              "chargerPowerKw": 180, "availableCount": 4, "totalCount": 4,
              "amenities": ["food", "restroom", "shopping", "wifi"],
              "rating": { "average": 4.5, "count": 30 }
            }
          ]
        }
        """
}
#endif
