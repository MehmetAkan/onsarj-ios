import Foundation
import OnsarjDomain
import Testing

@Suite("SavedPlace")
struct SavedPlaceTests {
    @Test("Ad kırpılır; boş ya da 80 karakteri aşan ad geçersizdir")
    func nameValidation() {
        #expect(SavedPlace.validName("  Annemler \n") == "Annemler")
        #expect(SavedPlace.validName("   ") == nil)
        #expect(SavedPlace.validName(String(repeating: "ğ", count: 80)) != nil)
        #expect(SavedPlace.validName(String(repeating: "ğ", count: 81)) == nil)
    }

    @Test("Adres kırpılır; boş adres gönderilmez, uzun adres 300 karaktere kısalır")
    func storedAddress() {
        #expect(SavedPlace.storedAddress(" Bağdat Cd. 5 ") == "Bağdat Cd. 5")
        #expect(SavedPlace.storedAddress("  ") == nil)
        #expect(SavedPlace.storedAddress(nil) == nil)
        #expect(SavedPlace.storedAddress(String(repeating: "a", count: 301))?.count == 300)
    }
}

@Suite("SavedPlace rota noktası")
struct SavedPlaceRoutePointTests {
    private static func place(_ kind: SavedPlace.Kind, address: String?) -> SavedPlace {
        SavedPlace(
            id: SavedPlace.ID("p"), kind: kind, name: "Moda Cd. 12", address: address,
            coordinate: GeoCoordinate(latitude: 40.98, longitude: 29.03), createdAt: Date(timeIntervalSince1970: 0))
    }

    @Test("Evde ad gösterim adıdır, alt satır adres ya da kayıt adı; diğerinde alt satır yalnızca adres")
    func subtitles() {
        #expect(Self.place(.home, address: "Kadıköy").routePoint(named: "Ev").subtitle == "Kadıköy")
        #expect(Self.place(.home, address: nil).routePoint(named: "Ev").subtitle == "Moda Cd. 12")
        let other = Self.place(.other, address: nil).routePoint(named: "Moda Cd. 12")
        #expect(other.displayName == "Moda Cd. 12")
        #expect(other.subtitle == nil)
        #expect(other.coordinate == GeoCoordinate(latitude: 40.98, longitude: 29.03))
    }
}
