// Geçici veri (K-23, K-26): backend hazır olana kadar gelir; backend bağlanınca dosya silinir. JSON, K-23 ek notu
// gereği kaynak dosyası değil dizge sabitidir. Ad ve koordinatlar ÖRNEKTİR; gerçeklik iddiası taşımaz.
//
// Antalya → Gaziantep yolları boyunca durak alternatifi olarak önerilen istasyonlar (`st_063`–`st_089`);
// `handwrittenJSON`'a eklenir. Ayrı dosyadadır: tek dosya uzunluk sınırını aşar.
#if DEBUG
extension FixtureStationRepository {
    static let roadsideJSON = """
        {
          "stations": [
            {
              "id": "st_063", "name": "Trugo Aksu Kundu Kavşağı", "availability": "available",
              "network": { "id": "net_trugo", "name": "Trugo", "logoUrl": "operator-togg" },
              "coordinate": { "latitude": 36.9350, "longitude": 30.8800 }
            },
            {
              "id": "st_064", "name": "Eşarj Serik Belek Kavşağı", "availability": "partial",
              "network": { "id": "net_esarj", "name": "Eşarj", "logoUrl": "operator-esarj" },
              "coordinate": { "latitude": 36.9150, "longitude": 31.0700 }
            },
            {
              "id": "st_065", "name": "Shell Recharge Serik D400", "availability": "partial",
              "network": { "id": "net_shell", "name": "Shell Recharge", "logoUrl": "operator-shell" },
              "coordinate": { "latitude": 36.9000, "longitude": 31.1600 }
            },
            {
              "id": "st_066", "name": "Voltrun Manavgat Side Yolu", "availability": "unknown",
              "network": { "id": "net_voltrun", "name": "Voltrun", "logoUrl": null },
              "coordinate": { "latitude": 36.8000, "longitude": 31.3900 }
            },
            {
              "id": "st_067", "name": "ZES Akseki Yol Üstü", "availability": "available",
              "network": { "id": "net_zes", "name": "ZES", "logoUrl": "operator-zes" },
              "coordinate": { "latitude": 37.0300, "longitude": 31.7500 }
            },
            {
              "id": "st_068", "name": "Eşarj Bozkır Çıkışı", "availability": "partial",
              "network": { "id": "net_esarj", "name": "Eşarj", "logoUrl": "operator-esarj" },
              "coordinate": { "latitude": 37.1500, "longitude": 32.0800 }
            },
            {
              "id": "st_069", "name": "Trugo Hadim Kavşağı", "availability": "available",
              "network": { "id": "net_trugo", "name": "Trugo", "logoUrl": "operator-togg" },
              "coordinate": { "latitude": 37.1700, "longitude": 32.4700 }
            },
            {
              "id": "st_070", "name": "Shell Recharge Taşkent Yolu", "availability": "partial",
              "network": { "id": "net_shell", "name": "Shell Recharge", "logoUrl": "operator-shell" },
              "coordinate": { "latitude": 37.1500, "longitude": 32.7800 }
            },
            {
              "id": "st_071", "name": "ZES Karaman Organize Sanayi", "availability": "available",
              "network": { "id": "net_zes", "name": "ZES", "logoUrl": "operator-zes" },
              "coordinate": { "latitude": 37.2100, "longitude": 33.3000 }
            },
            {
              "id": "st_072", "name": "Eşarj Ayrancı Kavşağı", "availability": "partial",
              "network": { "id": "net_esarj", "name": "Eşarj", "logoUrl": "operator-esarj" },
              "coordinate": { "latitude": 37.3600, "longitude": 33.6600 }
            },
            {
              "id": "st_073", "name": "Trugo Ereğli Batı", "availability": "available",
              "network": { "id": "net_trugo", "name": "Trugo", "logoUrl": "operator-togg" },
              "coordinate": { "latitude": 37.4800, "longitude": 33.9300 }
            },
            {
              "id": "st_074", "name": "ZES Ulukışla Otoyol", "availability": "partial",
              "network": { "id": "net_zes", "name": "ZES", "logoUrl": "operator-zes" },
              "coordinate": { "latitude": 37.5500, "longitude": 34.4600 }
            },
            {
              "id": "st_075", "name": "Voltrun Çiftehan Kaplıca Yolu", "availability": "unknown",
              "network": { "id": "net_voltrun", "name": "Voltrun", "logoUrl": null },
              "coordinate": { "latitude": 37.5000, "longitude": 34.7200 }
            },
            {
              "id": "st_076", "name": "Shell Recharge Tarsus Kuzey", "availability": "partial",
              "network": { "id": "net_shell", "name": "Shell Recharge", "logoUrl": "operator-shell" },
              "coordinate": { "latitude": 37.1700, "longitude": 35.0100 }
            },
            {
              "id": "st_077", "name": "Eşarj Adana Yakapınar", "availability": "available",
              "network": { "id": "net_esarj", "name": "Eşarj", "logoUrl": "operator-esarj" },
              "coordinate": { "latitude": 37.0100, "longitude": 35.6200 }
            },
            {
              "id": "st_078", "name": "ZES Ceyhan Doğu", "availability": "partial",
              "network": { "id": "net_zes", "name": "ZES", "logoUrl": "operator-zes" },
              "coordinate": { "latitude": 37.0400, "longitude": 35.9500 }
            },
            {
              "id": "st_079", "name": "Trugo Osmaniye Merkez", "availability": "available",
              "network": { "id": "net_trugo", "name": "Trugo", "logoUrl": "operator-togg" },
              "coordinate": { "latitude": 37.0800, "longitude": 36.2000 }
            },
            {
              "id": "st_080", "name": "Shell Recharge Bahçe Otoyol", "availability": "available",
              "network": { "id": "net_shell", "name": "Shell Recharge", "logoUrl": "operator-shell" },
              "coordinate": { "latitude": 37.1900, "longitude": 36.5500 }
            },
            {
              "id": "st_081", "name": "Eşarj Nurdağı Kavşağı", "availability": "available",
              "network": { "id": "net_esarj", "name": "Eşarj", "logoUrl": "operator-esarj" },
              "coordinate": { "latitude": 37.1700, "longitude": 36.7600 }
            },
            {
              "id": "st_082", "name": "Trugo Alanya Okurcalar", "availability": "available",
              "network": { "id": "net_trugo", "name": "Trugo", "logoUrl": "operator-togg" },
              "coordinate": { "latitude": 36.6600, "longitude": 31.7000 }
            },
            {
              "id": "st_083", "name": "Eşarj Alanya Mahmutlar", "availability": "available",
              "network": { "id": "net_esarj", "name": "Eşarj", "logoUrl": "operator-esarj" },
              "coordinate": { "latitude": 36.4900, "longitude": 32.1000 }
            },
            {
              "id": "st_084", "name": "ZES Gazipaşa Havalimanı Yolu", "availability": "partial",
              "network": { "id": "net_zes", "name": "ZES", "logoUrl": "operator-zes" },
              "coordinate": { "latitude": 36.2700, "longitude": 32.3200 }
            },
            {
              "id": "st_085", "name": "Shell Recharge Bozyazı Sahil", "availability": "available",
              "network": { "id": "net_shell", "name": "Shell Recharge", "logoUrl": "operator-shell" },
              "coordinate": { "latitude": 36.1000, "longitude": 33.0000 }
            },
            {
              "id": "st_086", "name": "Voltrun Aydıncık Liman", "availability": "unknown",
              "network": { "id": "net_voltrun", "name": "Voltrun", "logoUrl": null },
              "coordinate": { "latitude": 36.1400, "longitude": 33.3200 }
            },
            {
              "id": "st_087", "name": "Eşarj Silifke Atakent", "availability": "available",
              "network": { "id": "net_esarj", "name": "Eşarj", "logoUrl": "operator-esarj" },
              "coordinate": { "latitude": 36.3100, "longitude": 33.8000 }
            },
            {
              "id": "st_088", "name": "Trugo Erdemli Sahil", "availability": "partial",
              "network": { "id": "net_trugo", "name": "Trugo", "logoUrl": "operator-togg" },
              "coordinate": { "latitude": 36.6000, "longitude": 34.3100 }
            },
            {
              "id": "st_089", "name": "ZES Mersin Tarsus Yolu", "availability": "available",
              "network": { "id": "net_zes", "name": "ZES", "logoUrl": "operator-zes" },
              "coordinate": { "latitude": 36.8700, "longitude": 34.7700 }
            }
          ]
        }
        """
}
#endif
