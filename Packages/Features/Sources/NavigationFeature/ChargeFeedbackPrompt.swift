import Foundation
import Observation
import OnsarjCore
import OnsarjDomain

/// Şarjdan sonra sorulan "Cihaz sorunsuz çalıştı mı?" (backend `charge-feedback`). Yalnızca telefon ekranında
/// sorulur; araç ekranı soru göstermez.
///
/// Şarj bitince ("Şarj bitti", araçtan bitirme ya da şarj sürerken duraktan ayrılma) bir kez sorulur. Özellik
/// kapalıysa (`features.charge_feedback`) ya da gönderen yoksa sorulmaz. Sürücü "Evet" derse `ok`, "Sorun vardı"dan
/// sonra bir tür seçerse `problem` gider; kartı kapatırsa hiçbir istek gönderilmez (sözleşme: yanıt yoksa istek
/// yok). Gönderim bir kez denenir; başarısızsa yalnızca günlüğe yazılır, sürüş kesilmez.
@MainActor
@Observable
final class ChargeFeedbackPrompt {
    /// Kartın adımı.
    enum Step: Equatable {
        /// "Cihaz sorunsuz çalıştı mı?" — "Evet" / "Sorun vardı".
        case question
        /// "Ne sorun vardı?" — sorun türleri.
        case problemKinds
    }

    /// Kartta sorulan şarj.
    struct Question: Equatable {
        let station: Station.ID
        /// İstasyonun adı; kartın alt satırı.
        let stationName: String
        var step: Step
    }

    /// Kartta sunulan sorun türleri, sırasıyla.
    static let problemKinds: [StationReportKind] = [.outOfService, .accessProblem, .wrongInfo, .wrongLocation, .other]

    private(set) var question: Question?

    @ObservationIgnored private let sender: (any ChargeFeedbackSending)?
    @ObservationIgnored private let isEnabled: @Sendable () async -> Bool
    @ObservationIgnored private let journey: Journey.ID
    /// Bu yolculukta sorulmuş istasyonlar; aynı durak ikinci kez sorulmaz.
    @ObservationIgnored private var asked: Set<Station.ID> = []
    @ObservationIgnored private let log = Log(.journeys)

    /// - Parameters:
    ///   - sender: Yanıtın gönderileceği yer; `nil` ise soru hiç sorulmaz.
    ///   - isEnabled: Özelliğin açık olup olmadığı (`features.charge_feedback`).
    ///   - journey: Yanıtın ait olduğu yolculuk.
    init(
        sender: (any ChargeFeedbackSending)?, isEnabled: @escaping @Sendable () async -> Bool, journey: Journey.ID
    ) {
        self.sender = sender
        self.isEnabled = isEnabled
        self.journey = journey
    }

    /// Şarjı biten durağın istasyonu için soruyu açar; istasyon yoksa, daha önce sorulduysa ya da özellik kapalıysa
    /// bir şey yapmaz.
    func ask(about station: Station?) async {
        guard let station, sender != nil, !asked.contains(station.id) else { return }
        asked.insert(station.id)
        guard await isEnabled() else { return }
        question = Question(station: station.id, stationName: station.name, step: .question)
    }

    /// "Evet": cihaz sorunsuz çalıştı.
    func confirmOK() async {
        await answer(.ok)
    }

    /// "Sorun vardı": sorun türleri gösterilir.
    func showProblemKinds() {
        question?.step = .problemKinds
    }

    /// Sorun türü seçildi.
    func reportProblem(_ kind: StationReportKind) async {
        await answer(.problem(kind))
    }

    /// Kart kapandı; istek gönderilmez.
    func dismiss() {
        question = nil
    }

    /// Kart hemen kapanır, ardından yanıt gönderilir.
    private func answer(_ outcome: ChargeOutcome) async {
        guard let current = question, let sender else { return }
        question = nil
        do {
            try await sender.send(outcome, station: current.station, journey: journey)
        } catch {
            log.notice("Şarj sonucu gönderilemedi: \(error)")
        }
    }
}
