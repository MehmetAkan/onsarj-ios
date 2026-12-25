import CarPlay
import Foundation
import NavigationEngine
import Testing

@testable import CarPlayFeature

/// Araç ekranına yansıyan navigasyon: durum çevirisi, tahminlerin yuvarlanması ve manevra kartının yenilenmesi.
@Suite("CarPlay yönlendirme")
struct CarPlayGuidanceTests {
    private static let turn = NavigationManeuver(
        kind: .right, text: "Atatürk Caddesi'ne sağa dönün", distanceMeters: 340)

    @Test("Oturumun aşaması araçtaki yolculuğun durumuna çevrilir; rota alınamazsa yolculuk kapanır")
    func stateFromPhase() {
        #expect(CarPlayGuidanceState(.idle) == .idle)
        #expect(CarPlayGuidanceState(NavigationStatus(phase: .routing)) == .loading)
        #expect(CarPlayGuidanceState(NavigationStatus(phase: .failed(.offline))) == .idle)
        #expect(CarPlayGuidanceState(NavigationStatus(phase: .arrivedAtStop(stopIndex: 1))) == .atStop(stopIndex: 1))
        #expect(CarPlayGuidanceState(NavigationStatus(phase: .arrived)) == .arrived)
    }

    @Test("Yönlendirmede manevra ve hedefe kalan tahmin araca gider; eksik tahmin gönderilmez")
    func guidingCarriesEstimates() {
        let status = NavigationStatus(
            phase: .guiding, maneuver: Self.turn, distanceRemainingMeters: 12_340, drivingTimeRemaining: 601)
        guard case .guiding(let guidance) = CarPlayGuidanceState(status) else {
            Issue.record("Yönlendirme bekleniyordu")
            return
        }
        #expect(guidance.maneuver == Self.turn)
        #expect(guidance.maneuverEstimate == CarPlayTravelEstimate(meters: 340, seconds: nil))
        #expect(guidance.tripEstimate?.meters == 12_000)
        #expect(guidance.tripEstimate?.minutes == 11)

        let partial = NavigationStatus(phase: .guiding, distanceRemainingMeters: 5_000)
        guard case .guiding(let early) = CarPlayGuidanceState(partial) else {
            Issue.record("Yönlendirme bekleniyordu")
            return
        }
        #expect(early.maneuver == nil)
        #expect(early.tripEstimate == nil)
    }

    @Test("Hedefe kalan süre telefondakiyle aynıdır: kalan şarj süreleri dahil; verilmezse yalnızca sürüş")
    func tripEstimateIncludesCharging() {
        let status = NavigationStatus(phase: .guiding, distanceRemainingMeters: 100_000, drivingTimeRemaining: 3_600)
        guard case .guiding(let withCharging) = CarPlayGuidanceState(status, remainingTime: 5_400),
            case .guiding(let drivingOnly) = CarPlayGuidanceState(status)
        else {
            Issue.record("Yönlendirme bekleniyordu")
            return
        }
        #expect(withCharging.tripEstimate?.minutes == 90)
        #expect(drivingOnly.tripEstimate?.minutes == 60)
    }

    @Test("Mesafe görünen basamağa, süre yukarı dakikaya yuvarlanır")
    func estimateRounding() {
        #expect(CarPlayTravelEstimate(meters: 344, seconds: nil).meters == 340)
        #expect(CarPlayTravelEstimate(meters: 4_349, seconds: nil).meters == 4_300)
        #expect(CarPlayTravelEstimate(meters: 12_600, seconds: nil).meters == 13_000)
        #expect(CarPlayTravelEstimate(meters: -5, seconds: nil).meters == 0)
        #expect(CarPlayTravelEstimate(meters: 0, seconds: 61).minutes == 2)
        #expect(CarPlayTravelEstimate(meters: 0, seconds: 60).minutes == 1)
        #expect(CarPlayTravelEstimate(meters: 0, seconds: nil).minutes == nil)
    }

    @Test("Görünen değer değişmeyen tahmin eşittir; araca yeniden gönderilmez")
    func estimateChangesOnlyWithVisibleValue() {
        #expect(CarPlayTravelEstimate(meters: 342, seconds: 125) == CarPlayTravelEstimate(meters: 338, seconds: 170))
        #expect(CarPlayTravelEstimate(meters: 342, seconds: 125) != CarPlayTravelEstimate(meters: 330, seconds: 125))
        #expect(CarPlayTravelEstimate(meters: 342, seconds: 125) != CarPlayTravelEstimate(meters: 342, seconds: 185))
    }

    @Test("Araca giden ölçü 1 km'nin altında metre, üstünde kilometredir")
    func estimateUnits() {
        let near = CarPlayTravelEstimate(meters: 850, seconds: 90).travelEstimates
        #expect(near.distanceRemaining == Measurement(value: 850, unit: UnitLength.meters))
        #expect(near.timeRemaining == 120)
        let far = CarPlayTravelEstimate(meters: 4_300, seconds: nil).travelEstimates
        #expect(far.distanceRemaining == Measurement(value: 4.3, unit: UnitLength.kilometers))
        #expect(far.timeRemaining == 0)
    }

    @Test("Manevra kartı yalnızca tür ya da talimat değişince yenilenir; mesafe değişimi kartı yenilemez")
    func newManeuverDetection() {
        let closer = NavigationManeuver(kind: .right, text: Self.turn.text, distanceMeters: 120)
        let next = NavigationManeuver(kind: .left, text: "İnönü Bulvarı'na sola dönün", distanceMeters: 800)
        #expect(CarPlayGuidance.isNewManeuver(Self.turn, comparedTo: nil))
        #expect(!CarPlayGuidance.isNewManeuver(closer, comparedTo: Self.turn))
        #expect(CarPlayGuidance.isNewManeuver(next, comparedTo: Self.turn))
    }

    @Test("Her manevra türünün Apple karşılığı var; çıkışlar yönünü korur")
    @available(iOS 17.4, *)
    func maneuverTypes() {
        #expect(NavigationManeuver.Kind.right.carPlayType == .rightTurn)
        #expect(NavigationManeuver.Kind.sharpLeft.carPlayType == .sharpLeftTurn)
        #expect(NavigationManeuver.Kind.exitLeft.carPlayType == .highwayOffRampLeft)
        #expect(NavigationManeuver.Kind.exitRight.carPlayType == .highwayOffRampRight)
        #expect(NavigationManeuver.Kind.roundabout.carPlayType == .enterRoundabout)
        #expect(NavigationManeuver.Kind.arrive.carPlayType == .arriveAtDestination)
    }
}
