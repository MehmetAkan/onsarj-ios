// Geçici veri (K-23, K-26): backend hazır olana kadar gelir; backend bağlanınca dosya silinir. JSON, K-23 ek notu
// gereği kaynak dosyası değil dizge sabitidir. Ad ve koordinatlar ÖRNEKTİR; gerçeklik iddiası taşımaz.
//
// Yol kenarı istasyonlarının (iç yol ve ortak doğu kesimi, `st_063`–`st_081`; kıyı yolu
// `FixtureCoastalStationDetailJSON`'da) elle yazılmış detayı: tek CCS2 grubu; güç, soket sayısı,
// olanak ve puan plan fixture'ındaki kayıtla aynı. Tarihler `FixtureStationDetailJSON.anchor`'a göredir.
#if DEBUG
enum FixtureRoadsideStationDetailJSON {
    static let details = """
        {
          "st_063": {
            "address": "D400 Kundu Kavşağı, Aksu/Antalya",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 160, "total": 4, "available": 4 } ],
            "tariffs": [
              { "name": "Trugo", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe", "restroom"],
            "rating": { "average": 4.3, "count": 28 }
          },
          "st_064": {
            "address": "Belek Kavşağı, D400, Serik/Antalya",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 120, "total": 4, "available": 2 } ],
            "tariffs": [
              { "name": "Eşarj", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["restroom", "parking"],
            "rating": { "average": 4.0, "count": 12 }
          },
          "st_065": {
            "address": "D400 Karayolu, Serik/Antalya",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 180, "total": 6, "available": 5 } ],
            "tariffs": [
              { "name": "Shell Recharge", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe", "restroom", "shopping"],
            "rating": { "average": 4.5, "count": 41 }
          },
          "st_066": {
            "address": "Side Yolu Ayrımı, Manavgat/Antalya",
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
          "st_067": {
            "address": "D695 Karayolu, Akseki/Antalya",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 120, "total": 2, "available": 2 } ],
            "tariffs": [
              { "name": "ZES", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["cafe", "restroom"],
            "rating": { "average": 4.1, "count": 9 }
          },
          "st_068": {
            "address": "Konya Yolu Çıkışı, Bozkır/Konya",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 120, "total": 3, "available": 1 } ],
            "tariffs": [
              { "name": "Eşarj", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "restroom"],
            "rating": { "average": 3.9, "count": 7 }
          },
          "st_069": {
            "address": "Hadim Kavşağı, Hadim/Konya",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 160, "total": 2, "available": 2 } ],
            "tariffs": [
              { "name": "Trugo", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["cafe", "parking"],
            "rating": { "average": 4.2, "count": 6 }
          },
          "st_070": {
            "address": "Taşkent Yolu Ayrımı, Karaman",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 150, "total": 4, "available": 3 } ],
            "tariffs": [
              { "name": "Shell Recharge", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe", "restroom", "shopping"],
            "rating": { "average": 4.4, "count": 15 }
          },
          "st_071": {
            "address": "Organize Sanayi Bölgesi, Merkez/Karaman",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 180, "total": 4, "available": 4 } ],
            "tariffs": [
              { "name": "ZES", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "restroom", "wifi"],
            "rating": { "average": 4.2, "count": 19 }
          },
          "st_072": {
            "address": "Ayrancı Kavşağı, Ayrancı/Karaman",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 120, "total": 2, "available": 1 } ],
            "tariffs": [
              { "name": "Eşarj", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["restroom"],
            "rating": { "average": 3.8, "count": 5 }
          },
          "st_073": {
            "address": "Karaman Yolu, Ereğli/Konya",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 160, "total": 4, "available": 4 } ],
            "tariffs": [
              { "name": "Trugo", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe", "restroom"],
            "rating": { "average": 4.3, "count": 22 }
          },
          "st_074": {
            "address": "Otoyol Tesisi, Ulukışla/Niğde",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 180, "total": 4, "available": 3 } ],
            "tariffs": [
              { "name": "ZES", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe", "restroom", "parking", "wifi"],
            "rating": { "average": 4.6, "count": 48 }
          },
          "st_075": {
            "address": "Kaplıca Yolu, Çiftehan, Ulukışla/Niğde",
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
          "st_076": {
            "address": "Otoyol Tesisi, Tarsus/Mersin",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 300, "total": 6, "available": 4 } ],
            "tariffs": [
              { "name": "Shell Recharge", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe", "restroom", "shopping", "wifi"],
            "rating": { "average": 4.7, "count": 63 }
          },
          "st_077": {
            "address": "Yakapınar Kavşağı, Yüreğir/Adana",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 120, "total": 3, "available": 3 } ],
            "tariffs": [
              { "name": "Eşarj", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "restroom"],
            "rating": { "average": 4.0, "count": 11 }
          },
          "st_078": {
            "address": "Ceyhan Doğu Gişeleri, Ceyhan/Adana",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 180, "total": 4, "available": 2 } ],
            "tariffs": [
              { "name": "ZES", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["cafe", "restroom"],
            "rating": { "average": 4.1, "count": 14 }
          },
          "st_079": {
            "address": "Atatürk Caddesi, Merkez/Osmaniye",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 160, "total": 4, "available": 4 } ],
            "tariffs": [
              { "name": "Trugo", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe", "restroom", "wifi"],
            "rating": { "average": 4.4, "count": 26 }
          },
          "st_080": {
            "address": "Otoyol Tesisi, Bahçe/Osmaniye",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 180, "total": 4, "available": 4 } ],
            "tariffs": [
              { "name": "Shell Recharge", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["food", "cafe", "restroom", "shopping"],
            "rating": { "average": 4.5, "count": 33 }
          },
          "st_081": {
            "address": "Nurdağı Kavşağı, Nurdağı/Gaziantep",
            "timeZone": "Europe/Istanbul",
            "openingHours": { "alwaysOpen": true },
            "access": { "type": "public" },
            "lastSuccessfulChargeAt": "2026-11-17T07:30:00Z",
            "connectors": [ { "type": "ccs2", "maxPowerKw": 120, "total": 2, "available": 2 } ],
            "tariffs": [
              { "name": "Eşarj", "paymentMethods": ["contactless", "card", "app"], "pricePerKwh": "15.40",
                "pricePerMinute": null, "currency": "TRY" }
            ],
            "amenities": ["restroom", "parking"],
            "rating": { "average": 3.9, "count": 8 }
          }
        }
        """
}
#endif
