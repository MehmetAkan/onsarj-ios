import OnsarjDomain
import Testing

/// Yolculuk durum geçişleri, sözleşmedeki `POST /journeys/{id}/actions` tablosuyla aynı.
@Suite("Yolculuk durumu")
struct JourneyStateTests {
    @Test(
        "Geçerli geçişler",
        arguments: [
            (JourneyState.created, JourneyAction.start, JourneyState.navigating),
            (.navigating, .arriveAtCharger, .atCharger),
            (.atCharger, .startCharging, .charging),
            (.charging, .finishCharging(stationID: nil), .navigating),
            (.atCharger, .skipCharger, .navigating),
            (.charging, .pause, .paused),
            (.paused, .resume, .navigating),
            (.paused, .complete, .completed),
            (.created, .cancel, .cancelled),
        ])
    func allowed(from state: JourneyState, action: JourneyAction, to next: JourneyState) {
        #expect(state.applying(action) == next)
    }

    @Test(
        "Geçersiz geçişler",
        arguments: [
            (JourneyState.created, JourneyAction.complete),
            (.navigating, .start),
            (.navigating, .startCharging),
            (.created, .pause),
            (.completed, .cancel),
            (.cancelled, .resume),
        ])
    func rejected(from state: JourneyState, action: JourneyAction) {
        #expect(state.applying(action) == nil)
    }

    @Test("Yalnızca tamamlanan ve iptal edilen bitmiştir")
    func finished() {
        #expect(JourneyState.allCases.filter(\.isFinished) == [.completed, .cancelled])
    }
}
