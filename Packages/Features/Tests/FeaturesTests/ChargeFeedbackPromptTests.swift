import Foundation
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Şarjdan sonra "Cihaz sorunsuz çalıştı mı?": ne zaman sorulur, ne gönderilir.
@MainActor
@Suite("Navigasyon: şarj sonucu sorusu")
struct ChargeFeedbackPromptTests {
    /// Gönderilen yanıtları kaydeden sahte.
    actor RecordingSender: ChargeFeedbackSending {
        private(set) var sent: [ChargeOutcome] = []

        func send(_ outcome: ChargeOutcome, station: Station.ID, journey: Journey.ID) async throws {
            sent.append(outcome)
        }
    }

    private static func station(_ id: String, _ name: String) -> Station {
        Station(
            id: Station.ID(id), name: name, network: nil, coordinate: GeoCoordinate(latitude: 36.88, longitude: 30.70),
            availability: .unknown)
    }

    private static let station = station("st_1", "Örnek İstasyon")

    private func prompt(enabled: Bool, sender: RecordingSender? = RecordingSender()) -> ChargeFeedbackPrompt {
        ChargeFeedbackPrompt(sender: sender, isEnabled: { enabled }, journey: Journey.ID("jr_1"))
    }

    @Test("Özellik açıksa sorulur; aynı istasyon ikinci kez sorulmaz")
    func asksOnce() async {
        let prompt = prompt(enabled: true)
        await prompt.ask(about: Self.station)
        #expect(prompt.question?.stationName == "Örnek İstasyon")
        #expect(prompt.question?.step == .question)
        prompt.dismiss()
        await prompt.ask(about: Self.station)
        #expect(prompt.question == nil)
    }

    @Test("Özellik kapalıysa, istasyon yoksa ya da gönderen yoksa sorulmaz")
    func doesNotAsk() async {
        let disabled = prompt(enabled: false)
        await disabled.ask(about: Self.station)
        #expect(disabled.question == nil)
        let enabled = prompt(enabled: true)
        await enabled.ask(about: nil)
        #expect(enabled.question == nil)
        let noSender = prompt(enabled: true, sender: nil)
        await noSender.ask(about: Self.station)
        #expect(noSender.question == nil)
    }

    @Test("'Evet' ok gönderir; sorun türü problem gönderir; kapatmak hiçbir şey göndermez")
    func answers() async {
        let sender = RecordingSender()
        let prompt = prompt(enabled: true, sender: sender)
        await prompt.ask(about: Self.station)
        await prompt.confirmOK()
        #expect(prompt.question == nil)

        await prompt.ask(about: Self.station("st_2", "İkinci"))
        prompt.showProblemKinds()
        #expect(prompt.question?.step == .problemKinds)
        await prompt.reportProblem(.accessProblem)

        await prompt.ask(about: Self.station("st_3", "Üçüncü"))
        prompt.dismiss()
        #expect(await sender.sent == [.ok, .problem(.accessProblem)])
    }
}
