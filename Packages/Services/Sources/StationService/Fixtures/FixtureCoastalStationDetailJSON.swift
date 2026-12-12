// Geçici veri (K-23, K-26): backend hazır olana kadar gelir; backend bağlanınca dosya silinir. JSON, K-23 ek notu
// gereği kaynak dosyası değil dizge sabitidir. Ad ve koordinatlar ÖRNEKTİR; gerçeklik iddiası taşımaz.
//
// Kıyı yolu istasyonlarının (`st_082`–`st_089`) elle yazılmış detayı; biçim `FixtureRoadsideStationDetailJSON` ile
// aynı. Tarihler `FixtureStationDetailJSON.anchor`'a göredir.
#if DEBUG
enum FixtureCoastalStationDetailJSON {
    static let details = """
        {
          "st_082": {
            "address": "D400 Karayolu, Okurcalar, Alanya/Antalya",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 160, "total": 2, "available": 2 } ],
            "tariffs": [
              { "name": "Trugo", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe"],
            "rating": { "average": 4.2, "count": 17 }
          },
          "st_083": {
            "address": "Barbaros Caddesi, Mahmutlar, Alanya/Antalya",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 120, "total": 3, "available": 3 } ],
            "tariffs": [
              { "name": "Eşarj", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "restroom", "wifi"],
            "rating": { "average": 4.1, "count": 21 }
          },
          "st_084": {
            "address": "Havalimanı Yolu, Gazipaşa/Antalya",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 120, "total": 2, "available": 1 } ],
            "tariffs": [
              { "name": "ZES", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["cafe", "restroom"],
            "rating": { "average": 4.0, "count": 10 }
          },
          "st_085": {
            "address": "Sahil Yolu, Bozyazı/Mersin",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 150, "total": 4, "available": 4 } ],
            "tariffs": [
              { "name": "Shell Recharge", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe", "restroom"],
            "rating": { "average": 4.3, "count": 18 }
          },
          "st_086": {
            "address": "Liman Yolu, Aydıncık/Mersin",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 60, "total": 2, "available": null } ],
            "tariffs": [
              { "name": "Voltrun", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["parking"],
            "rating": null
          },
          "st_087": {
            "address": "Atakent Sahil Yolu, Silifke/Mersin",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 120, "total": 2, "available": 2 } ],
            "tariffs": [
              { "name": "Eşarj", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["restroom"],
            "rating": { "average": 3.9, "count": 6 }
          },
          "st_088": {
            "address": "D400 Karayolu, Erdemli/Mersin",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 160, "total": 4, "available": 3 } ],
            "tariffs": [
              { "name": "Trugo", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe", "restroom"],
            "rating": { "average": 4.3, "count": 20 }
          },
          "st_089": {
            "address": "Tarsus Yolu, Akdeniz/Mersin",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 180, "total": 4, "available": 4 } ],
            "tariffs": [
              { "name": "ZES", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "restroom", "shopping", "wifi"],
            "rating": { "average": 4.5, "count": 30 }
          }
        }
        """
}
#endif
