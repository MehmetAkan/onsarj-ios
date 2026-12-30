// Şema: `POST /stations/{id}/charge-feedback` istek gövdesi (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import OnsarjDomain

/// Şarj sonucunun gövdesi: `outcome` `ok | problem`; `kind` (`StationReportKind`) yalnızca `problem` ile gider.
/// `comment` istemcide sorulmadığı için gönderilmez.
struct ChargeFeedbackDTO: Codable, Equatable {
    static let ok = "ok"
    static let problem = "problem"

    var journeyID: String
    var outcome: String
    var kind: String?

    enum CodingKeys: String, CodingKey {
        case outcome, kind
        case journeyID = "journey_id"
    }

    init(journeyID: String, outcome: String, kind: String?) {
        self.journeyID = journeyID
        self.outcome = outcome
        self.kind = kind
    }

    init(_ outcome: ChargeOutcome, journey: Journey.ID) {
        switch outcome {
        case .ok: self.init(journeyID: journey.rawValue, outcome: Self.ok, kind: nil)
        case .problem(let kind): self.init(journeyID: journey.rawValue, outcome: Self.problem, kind: kind?.rawValue)
        }
    }
}
