/// Yolculuğun durumunu ilerleten eylem (`POST /journeys/{id}/actions`). Geçerli geçişler `JourneyState.applying`.
public struct JourneyAction: Sendable, Hashable {
    public enum Kind: Sendable, Hashable, CaseIterable {
        case start
        case arriveAtCharger
        case startCharging
        case finishCharging
        case skipCharger
        case pause
        case resume
        case complete
        case cancel
    }

    public let kind: Kind
    /// Yalnızca `finishCharging` ile: şarjın yapıldığı durağın istasyonu (etkin planın şarj duraklarından biri).
    public let stationID: Station.ID?

    /// - Parameter stationID: Yalnızca `finishCharging` ile verilir; diğer eylemlerde sunucu isteği reddeder.
    public init(kind: Kind, stationID: Station.ID? = nil) {
        self.kind = kind
        self.stationID = stationID
    }

    public static let start = JourneyAction(kind: .start)
    public static let arriveAtCharger = JourneyAction(kind: .arriveAtCharger)
    public static let startCharging = JourneyAction(kind: .startCharging)
    public static let skipCharger = JourneyAction(kind: .skipCharger)
    public static let pause = JourneyAction(kind: .pause)
    public static let resume = JourneyAction(kind: .resume)
    public static let complete = JourneyAction(kind: .complete)
    public static let cancel = JourneyAction(kind: .cancel)

    /// Şarj bitti; istasyon verilirse sunucu şarjın yapıldığı durağı kaydeder.
    public static func finishCharging(stationID: Station.ID?) -> JourneyAction {
        JourneyAction(kind: .finishCharging, stationID: stationID)
    }
}
