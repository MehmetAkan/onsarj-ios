import Foundation
import OnsarjDomain
import Testing

@testable import CarPlayFeature

/// Araçtaki durak uyarılarının içeriği: düğmeler, süre, metin çeşitleri ve batarya listesi.
@Suite("CarPlay: durak uyarıları")
struct CarPlayStopPromptTests {
    @Test("Durağa varış: \"Şarja başla\" / \"Durağı atla\", sürücü seçene kadar kalır")
    func arrivedAtCharger() {
        let content = CarPlayPromptContent(.arrivedAtCharger(stopIndex: 0, name: "ZES Kestel", chargeMinutes: 25))
        #expect(content.primary.action == .startCharging)
        #expect(content.secondary?.action == .skipStop)
        #expect(content.duration == 0)
        #expect(content.titles.count == 2)
        #expect(content.titles[0].contains("ZES Kestel"))
        #expect(content.subtitles.count == 1)
    }

    @Test("Şarj sürerken: \"Şarj bitti\" batarya listesini açar; ikinci düğme yok")
    func charging() {
        let content = CarPlayPromptContent(.charging(stopIndex: 1, name: "Konya", plannedBattery: 80))
        #expect(content.primary.action == .chooseChargedBattery)
        #expect(content.secondary == nil)
        #expect(content.duration == 0)
    }

    @Test("Yönlendirme sürerken çıkan uyarılar süreyle kapanır; sıradaki dönüşü uzun süre örtmez")
    func guidingPromptsExpire() {
        let check = CarPlayPromptContent(.batteryCheck(stopIndex: 0, departed: true, suggestedBattery: 22))
        let proposal = CarPlayPromptContent(
            .proposal(planID: RoutePlan.ID("p2"), arrival: .now, deltaMinutes: 12, chargeStops: 2))
        #expect(check.duration == CarPlayPromptContent.guidingDuration)
        #expect(proposal.duration == CarPlayPromptContent.guidingDuration)
        #expect(check.primary.action == .chooseCheckedBattery)
        #expect(check.secondary?.action == .dismissBatteryCheck)
        #expect(proposal.primary.action == .applyProposal)
        #expect(proposal.secondary?.action == .dismissProposal)
    }

    @Test("Metin çeşitleri uzundan kısaya; en kısası da tek başına anlamlı")
    func variantsShrink() {
        let proposal = CarPlayPromptContent(
            .proposal(planID: RoutePlan.ID("p2"), arrival: .now, deltaMinutes: -5, chargeStops: 2))
        #expect(proposal.subtitles.count == 3)
        #expect(zip(proposal.subtitles, proposal.subtitles.dropFirst()).allSatisfy { $0.count > $1.count })
        let noDelta = CarPlayPromptContent(
            .proposal(planID: RoutePlan.ID("p2"), arrival: .now, deltaMinutes: nil, chargeStops: 2))
        #expect(noDelta.subtitles.count == 2)
        let noArrival = CarPlayPromptContent(
            .proposal(planID: RoutePlan.ID("p2"), arrival: nil, deltaMinutes: nil, chargeStops: 2))
        #expect(noArrival.subtitles.count == 1)
        for prompt in Self.allPrompts {
            let content = CarPlayPromptContent(prompt)
            #expect(!content.titles.isEmpty)
            #expect(content.titles.allSatisfy { !$0.isEmpty })
            #expect(zip(content.titles, content.titles.dropFirst()).allSatisfy { $0.count >= $1.count })
            #expect(!content.reopenTitle.isEmpty)
        }
    }

    @Test("Hedefe varış: \"Yolculuğu bitir\"; ad yoksa tek başlık")
    func arrivedAtDestination() {
        #expect(CarPlayPromptContent(.arrivedAtDestination(name: "Gaziantep")).titles.count == 2)
        let unnamed = CarPlayPromptContent(.arrivedAtDestination(name: nil))
        #expect(unnamed.titles.count == 1)
        #expect(unnamed.primary.action == .finishTrip)
    }

    @Test("Aynı karar değeri değişse de aynı kimliği taşır; uyarı yeniden çıkmaz")
    func identity() {
        let planned = CarPlayStopPrompt.charging(stopIndex: 1, name: "Konya", plannedBattery: 80)
        let corrected = CarPlayStopPrompt.charging(stopIndex: 1, name: "Konya", plannedBattery: 65)
        #expect(planned != corrected)
        #expect(planned.identity == corrected.identity)
        let nextStop = CarPlayStopPrompt.charging(stopIndex: 2, name: "Konya", plannedBattery: 80)
        #expect(planned.identity != nextStop.identity)
    }

    @Test("Batarya listesi: önerilen ilk satır, ardından basamaklar; aynı değer iki kez yazılmaz")
    func batteryOptions() {
        let charged = CarPlayBatteryOptions.chargedSteps
        #expect(CarPlayBatteryOptions.options(suggested: 80, steps: charged) == [80, 70, 90, 100])
        #expect(CarPlayBatteryOptions.options(suggested: 85, steps: charged) == [85, 70, 80, 90, 100])
        #expect(CarPlayBatteryOptions.options(suggested: nil, steps: charged) == charged)
        #expect(CarPlayBatteryOptions.options(suggested: 140, steps: charged) == [100, 70, 80, 90])
        #expect(
            CarPlayBatteryOptions.options(suggested: 22, steps: CarPlayBatteryOptions.checkSteps)
                == [22, 20, 40, 60, 80, 100])
    }

    private static let allPrompts: [CarPlayStopPrompt] = [
        .arrivedAtCharger(stopIndex: 0, name: "ZES Kestel", chargeMinutes: nil),
        .charging(stopIndex: 0, name: "ZES Kestel", plannedBattery: nil),
        .batteryCheck(stopIndex: 0, departed: false, suggestedBattery: 30),
        .proposal(planID: RoutePlan.ID("p2"), arrival: nil, deltaMinutes: nil, chargeStops: 0),
        .arrivedAtDestination(name: "Gaziantep"),
    ]
}
