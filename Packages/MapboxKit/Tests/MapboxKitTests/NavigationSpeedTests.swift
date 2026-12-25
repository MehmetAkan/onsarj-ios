import Foundation
import Testing

@testable import NavigationEngine

/// Yön kartındaki yol adı kısaltması ve hız göstergesinin değerleri.
@Suite("Yol adı ve hız")
struct NavigationSpeedTests {
    @Test(
        "Yol türü kısaltılır, ad sözcükleri kalır",
        arguments: [
            ("3150. Sokak", "3150. Sok."),
            ("Akçam Caddesi", "Akçam Cad."),
            ("İSTİKLAL CADDESİ", "İSTİKLAL Cad."),
            ("Mustafa Kemal Atatürk Bulvarı", "Mustafa Kemal Atatürk Bul."),
            ("Kızılay Meydanı", "Kızılay Mey."),
            ("Bahçelievler Mahallesi 12. Sokağı", "Bahçelievler Mah. 12. Sok."),
            ("Antalya-Isparta Yolu", "Antalya-Isparta Yolu"),
            ("Kuzey Marmara Otoyolu", "Kuzey Marmara Otoyolu"),
            ("Sokakçı  Sk.", "Sokakçı Sk."),
        ])
    func abbreviates(name: String, expected: String) {
        #expect(RoadNameAbbreviation.abbreviated(name) == expected)
    }

    @Test("Ad yoksa yol numarası, ikisi de yoksa ad yok")
    func fallsBackToCode() {
        #expect(RoadNameAbbreviation.roadName(names: ["Akçam Caddesi"], codes: ["D 400"]) == "Akçam Cad.")
        #expect(RoadNameAbbreviation.roadName(names: [" "], codes: ["D 400"]) == "D 400")
        #expect(RoadNameAbbreviation.roadName(names: nil, codes: ["", "O-4"]) == "O-4")
        #expect(RoadNameAbbreviation.roadName(names: [], codes: nil) == nil)
    }

    @Test("Hız km/sa'ya yuvarlanır; ölçülemeyen hız ve bilinmeyen sınır boş kalır")
    func speedValues() {
        let moving = NavigationSpeed(metersPerSecond: 13.9, limit: Measurement(value: 50, unit: .kilometersPerHour))
        #expect(moving == NavigationSpeed(current: 50, limit: 50))
        #expect(!moving.isOverLimit)

        let stopped = NavigationSpeed(metersPerSecond: 0, limit: nil)
        #expect(stopped == NavigationSpeed(current: 0, limit: nil))

        let invalid = NavigationSpeed(metersPerSecond: -1, limit: Measurement(value: 90, unit: .kilometersPerHour))
        #expect(invalid == NavigationSpeed(current: nil, limit: 90))
        #expect(!invalid.isOverLimit)

        let unlimited = NavigationSpeed(
            metersPerSecond: 30, limit: Measurement(value: .infinity, unit: .kilometersPerHour))
        #expect(unlimited.limit == nil)

        let miles = NavigationSpeed(metersPerSecond: 10, limit: Measurement(value: 30, unit: .milesPerHour))
        #expect(miles.limit == 48)
    }

    @Test("Sınır 1 km/sa bile aşılınca aşım sayılır")
    func overLimit() {
        #expect(NavigationSpeed(current: 51, limit: 50).isOverLimit)
        #expect(!NavigationSpeed(current: 50, limit: 50).isOverLimit)
        #expect(!NavigationSpeed(current: 120, limit: nil).isOverLimit)
    }
}
