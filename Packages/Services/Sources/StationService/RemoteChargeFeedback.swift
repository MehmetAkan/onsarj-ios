import Networking
import OnsarjDomain

/// Şarj sonucunun backend'e bildirimi (`POST /stations/{id}/charge-feedback`), oturumun token'ıyla.
public struct RemoteChargeFeedback: ChargeFeedbackSending {
    private let client: APIClient

    /// - Parameter client: Oturumun token'ını gönderen istemci.
    public init(client: APIClient) {
        self.client = client
    }

    public func send(_ outcome: ChargeOutcome, station: Station.ID, journey: Journey.ID) async throws {
        let request = try StationUserRequests.chargeFeedback(outcome, station: station, journey: journey)
        _ = try await StationRequestSender.send(request, with: client)
    }
}
