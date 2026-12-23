#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Storage
import Testing

@testable import TripService

/// Yolculuğun canlı hali: gerçek istemci (`RemoteJourneyLiveUpdates`) bellekteki yolculuk sunucusunun akışına ve
/// yoklamasına bağlı.
@Suite("Yolculuk canlı akışı")
struct JourneyLiveUpdatesTests {
    private static let planID = "plan_ok"
    private static let eta = Date(timeIntervalSince1970: 1_796_830_000)

    private let backend: FixtureJourneyBackend
    private let client: APIClient
    private let repository: RemoteJourneyRepository

    init() throws {
        backend = FixtureJourneyBackend(
            plans: { _ in
                FixtureJourneyPlan(
                    isFeasible: true, originName: "Antalya", destinationName: "Gaziantep", distanceM: 623_000,
                    totalDurationS: 33_480, chargeStopCount: 1)
            },
            forecasts: { _, _ in
                FixtureJourneyForecast(
                    currentSocFraction: 0.6, remainingDistanceM: 400_000, remainingDurationS: 18_000,
                    points: [
                        .init(stationID: "st_1", waypointIndex: 1, arrivalSocFraction: 0.2, eta: Self.eta),
                        .init(stationID: nil, waypointIndex: 2, arrivalSocFraction: 0.05, eta: Self.eta),
                    ])
            })
        client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: backend.routes),
            tokens: StaticTokens())
        repository = RemoteJourneyRepository(client: client, database: try LocalDatabase.inMemory())
    }

    private var live: RemoteJourneyLiveUpdates {
        RemoteJourneyLiveUpdates(
            client: client,
            timing: .init(
                pollInterval: .milliseconds(20), streamRetryInterval: .milliseconds(50),
                minimumStreamDuration: .seconds(10), reconnectDelay: .milliseconds(10)))
    }

    private func navigatingJourney(battery: Int? = nil) async throws -> Journey {
        let journey = try await repository.create(from: RoutePlan.ID(Self.planID))
        _ = try await repository.perform(.start, on: journey.id, expectedVersion: nil)
        try await repository.report(
            JourneyPosition(
                coordinate: GeoCoordinate(latitude: 37.0, longitude: 31.5), horizontalAccuracyMeters: nil,
                battery: battery.map { BatteryLevel(percent: $0) }, recordedAt: .now),
            for: journey.id)
        return journey
    }

    @Test("Akış yolculuğu ve tahmini verir; tahmin planın noktalarıyla eşlenir")
    func streamDeliversForecast() async throws {
        let journey = try await navigatingJourney()
        var updates = live.updates(for: journey.id).makeAsyncIterator()
        guard case .journey(let current) = await updates.next() else {
            Issue.record("journey bekleniyordu")
            return
        }
        #expect(current.state == .navigating)
        guard case .forecast(let forecast?) = await updates.next() else {
            Issue.record("forecast bekleniyordu")
            return
        }
        #expect(forecast.planID == RoutePlan.ID(Self.planID))
        #expect(forecast.currentBattery == BatteryLevel(percent: 60))
        #expect(!forecast.isBatteryMeasured)
        #expect(forecast.chargeStops.map(\.waypointIndex) == [1])
        #expect(forecast.point(at: 2)?.arrivalBattery == BatteryLevel(percent: 5))
        #expect(forecast.point(at: 2)?.isBelowReserve == true)
        #expect(forecast.destination.arrival == Self.eta)
    }

    @Test("Ölçülmüş batarya tahmine geçer; hal değişmeyince akış boş kapanır ve yoklamaya geçilir")
    func measuredAndPolling() async throws {
        let journey = try await navigatingJourney(battery: 70)
        var updates = live.updates(for: journey.id).makeAsyncIterator()
        _ = await updates.next()
        guard case .forecast(let streamed?) = await updates.next() else {
            Issue.record("forecast bekleniyordu")
            return
        }
        #expect(streamed.isBatteryMeasured)
        #expect(streamed.currentBattery == BatteryLevel(percent: 70))
        guard case .journey = await updates.next() else {
            Issue.record("yoklamada journey bekleniyordu")
            return
        }
        guard case .forecast(let polled?) = await updates.next() else {
            Issue.record("yoklamada forecast bekleniyordu")
            return
        }
        #expect(polled == streamed)
    }

    @Test("Yolculuk bitince son hal verilir ve akış biter; bilinmeyen yolculukta akış hemen biter")
    func finishes() async throws {
        let journey = try await navigatingJourney()
        _ = try await repository.perform(.cancel, on: journey.id, expectedVersion: nil)
        var collected: [JourneyUpdate] = []
        for await update in live.updates(for: journey.id) {
            collected.append(update)
        }
        guard case .journey(let last) = collected.last else {
            Issue.record("journey bekleniyordu")
            return
        }
        #expect(last.state == .cancelled)
        var missing = 0
        for await _ in live.updates(for: Journey.ID("yok")) { missing += 1 }
        #expect(missing == 0)
    }
}
#endif
