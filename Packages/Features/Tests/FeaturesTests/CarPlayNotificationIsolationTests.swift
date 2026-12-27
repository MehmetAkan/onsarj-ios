import CarPlay
import CoreLocation
import Dispatch
import MapKit
import NavigationEngine
import Testing

@testable import CarPlayFeature

/// CarPlay arka plan bildirim sorularını ana iş parçacığı dışından sorar (XPC yanıt kuyruğu). Yanıtlayan metotlar
/// ana aktöre bağlı olsaydı Swift 6'nın çalışma zamanı denetimi uygulamayı durdururdu (2026-12-27 çökmesi).
@Suite("CarPlay: geri çağrılar ana iş parçacığı dışından gelebilir")
@MainActor
struct CarPlayNotificationIsolationTests {
    private func makeHandler() -> CarPlayMapTemplateHandler {
        CarPlayMapTemplateHandler(
            screen: CarPlayMapScreen(
                navigation: NavigationSession(mode: .simulated),
                stationRepository: RecordingStationRepository(),
                locationUpdates: { AsyncStream { $0.finish() } },
                initialRegion: nil))
    }

    @Test("Manevra, manevra güncellemesi ve durak uyarısı soruları arka plan kuyruğunda çökmeden yanıtlanır")
    func notificationQuestionsOffMainQueue() async {
        let handler = makeHandler()
        nonisolated(unsafe) let template = CPMapTemplate()
        nonisolated(unsafe) let maneuver = CPManeuver()
        nonisolated(unsafe) let estimates = CPTravelEstimates(
            distanceRemaining: Measurement(value: 1, unit: .kilometers), timeRemaining: 60)
        nonisolated(unsafe) let alert = CPNavigationAlert(
            titleVariants: ["Durak"], subtitleVariants: [], image: nil,
            primaryAction: CPAlertAction(title: "Tamam", style: .default) { _ in },
            secondaryAction: nil, duration: 5)

        let answers = await withCheckedContinuation { continuation in
            DispatchQueue.global()
                .async {
                    dispatchPrecondition(condition: .notOnQueue(.main))
                    continuation.resume(returning: [
                        handler.mapTemplate(template, shouldShowNotificationFor: maneuver),
                        handler.mapTemplate(template, shouldUpdateNotificationFor: maneuver, with: estimates),
                        handler.mapTemplate(template, shouldShowNotificationFor: alert),
                    ])
                }
        }
        #expect(answers == [true, true, true])
    }

    @Test("Şablon kalkma bildirimi arka plan kuyruğundan gelince iş ana iş parçacığında yapılır")
    func templateDisappearedOffMainQueue() async {
        let handler = makeHandler()
        nonisolated(unsafe) let template = CPMapTemplate()
        let delivered = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            handler.onTemplateDisappeared = { received in
                dispatchPrecondition(condition: .onQueue(.main))
                continuation.resume(returning: received === template)
            }
            DispatchQueue.global()
                .async {
                    dispatchPrecondition(condition: .notOnQueue(.main))
                    handler.templateDidDisappear(template, animated: true)
                }
        }
        #expect(delivered)
    }

    @Test("Uyarı kapanınca çalışan tamamlama bloğu arka plan kuyruğundan çağrılınca iş ana iş parçacığında yapılır")
    func dismissalCompletionOffMainQueue() async {
        let ranOnMain = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            let completion = CarPlayCallbackHop.completion {
                dispatchPrecondition(condition: .onQueue(.main))
                continuation.resume(returning: true)
            }
            DispatchQueue.global()
                .async {
                    dispatchPrecondition(condition: .notOnQueue(.main))
                    completion(true)
                }
        }
        #expect(ranOnMain)
    }

    @Test("Ana iş parçacığından gelen çağrıda iş anında yapılır; işlem sırası değişmez")
    func hopRunsSynchronouslyOnMain() {
        var order: [String] = []
        CarPlayCallbackHop.run { order.append("iş") }
        CarPlayCallbackHop.completion { order.append("tamamlama") }(true)
        order.append("sonra")
        #expect(order == ["iş", "tamamlama", "sonra"])
    }

    @Test("Araçtan iptal, uyarı kapanması ve yolculuk başlatma ana iş parçacığında anında iletilir")
    func carCallbacksOnMainAreSynchronous() {
        let handler = makeHandler()
        let template = CPMapTemplate()
        var received: [String] = []
        handler.onNavigationCancelled = { received.append("iptal") }
        handler.onAlertDismissed = { _ in received.append("uyarı") }
        handler.onTripStarted = { _ in received.append("başlat") }
        handler.mapTemplateDidCancelNavigation(template)
        handler.mapTemplate(template, didDismiss: Self.alert(), dismissalContext: .userDismissed)
        handler.mapTemplate(template, startedTrip: Self.trip(), using: Self.choice())
        #expect(received == ["iptal", "uyarı", "başlat"])
    }

    @Test("Araçtan iptal arka plan kuyruğundan gelince iş ana iş parçacığında yapılır")
    func navigationCancelledOffMainQueue() async {
        let handler = makeHandler()
        nonisolated(unsafe) let template = CPMapTemplate()
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            handler.onNavigationCancelled = {
                dispatchPrecondition(condition: .onQueue(.main))
                continuation.resume()
            }
            Self.offMain { handler.mapTemplateDidCancelNavigation(template) }
        }
    }

    @Test("Durak uyarısının kapanması arka plan kuyruğundan gelince iş ana iş parçacığında yapılır")
    func alertDismissedOffMainQueue() async {
        let handler = makeHandler()
        nonisolated(unsafe) let template = CPMapTemplate()
        nonisolated(unsafe) let alert = Self.alert()
        let same = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            handler.onAlertDismissed = { dismissed in
                dispatchPrecondition(condition: .onQueue(.main))
                continuation.resume(returning: dismissed === alert)
            }
            Self.offMain { handler.mapTemplate(template, didDismiss: alert, dismissalContext: .timeout) }
        }
        #expect(same)
    }

    @Test("Araçtan yolculuk başlatma arka plan kuyruğundan gelince iş ana iş parçacığında yapılır")
    func tripStartedOffMainQueue() async {
        let handler = makeHandler()
        nonisolated(unsafe) let template = CPMapTemplate()
        nonisolated(unsafe) let trip = Self.trip()
        nonisolated(unsafe) let choice = Self.choice()
        let same = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            handler.onTripStarted = { started in
                dispatchPrecondition(condition: .onQueue(.main))
                continuation.resume(returning: started === choice)
            }
            Self.offMain { handler.mapTemplate(template, startedTrip: trip, using: choice) }
        }
        #expect(same)
    }

    private static func offMain(_ body: @escaping @Sendable () -> Void) {
        DispatchQueue.global()
            .async {
                dispatchPrecondition(condition: .notOnQueue(.main))
                body()
            }
    }

    private static func alert() -> CPNavigationAlert {
        CPNavigationAlert(
            titleVariants: ["Durak"], subtitleVariants: [], image: nil,
            primaryAction: CPAlertAction(title: "Tamam", style: .default) { _ in },
            secondaryAction: nil, duration: 5)
    }

    private static func choice() -> CPRouteChoice {
        CPRouteChoice(summaryVariants: ["Rota"], additionalInformationVariants: [], selectionSummaryVariants: [])
    }

    private static func trip() -> CPTrip {
        CPTrip(origin: .forCurrentLocation(), destination: .forCurrentLocation(), routeChoices: [choice()])
    }
}
