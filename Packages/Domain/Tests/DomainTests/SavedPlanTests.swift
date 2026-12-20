import Foundation
import OnsarjDomain
import Testing

@Suite("SavedPlan")
struct SavedPlanTests {
    @Test("Ad kırpılır; boş ya da 80 karakteri aşan ad geçersizdir")
    func nameValidation() {
        #expect(SavedPlan.validName("  İzmir yolu \n") == "İzmir yolu")
        #expect(SavedPlan.validName("   ") == nil)
        #expect(SavedPlan.validName(String(repeating: "ş", count: 80)) != nil)
        #expect(SavedPlan.validName(String(repeating: "ş", count: 81)) == nil)
    }

    @Test("Noktalar başlangıç, ara noktalar ve hedef sırasıyla")
    func pointsOrder() {
        let point = { (name: String) in
            SavedPlan.Point(name: name, coordinate: GeoCoordinate(latitude: 41, longitude: 29))
        }
        let plan = SavedPlan(
            id: SavedPlan.ID("s1"), name: "Yol", origin: point("A"), via: [point("B"), point("C")],
            destination: point("D"), vehicleID: nil, startBattery: BatteryLevel(percent: 80), distanceKm: nil,
            totalDurationMinutes: nil, chargeStopCount: nil, createdAt: Date(timeIntervalSince1970: 0))
        #expect(plan.points.map(\.name) == ["A", "B", "C", "D"])
    }
}
