import Foundation
import Networking
import OnsarjCore
import OnsarjDomain

/// Yolculuğun canlı hali (K-11; sözleşme 1.5.0): önce SSE akışı (`GET /journeys/{id}/events`), olmazsa yoklama
/// (`GET /journeys/{id}`, 15 sn).
///
/// - **Akış:** sunucu akışı en çok 5 dakikada kapatır; istemci son `id` ile (`Last-Event-ID`) yeniden bağlanır, hal
///   değişmediyse olaylar tekrarlanmaz. Yolculuk bitince son `journey` olayıyla akış biter.
/// - **Yoklama:** akış açılamaz, koparsa, `429 too_many_streams` dönerse ya da bağlantı olay getirmeden hemen
///   kapanırsa `pollInterval`'da bir yoklanır; `streamRetryInterval` sonra akış yeniden denenir.
/// - Bağlantı yokken hata verilmez, yoklama sürer (CLAUDE.md 5.5). `404` yolculuk yok demektir: akış biter.
/// - Akışı tüketen görev iptal edilince (uygulama arka plana geçti, navigasyon bitti) bağlantı kapanır.
public struct RemoteJourneyLiveUpdates: JourneyLiveUpdating {
    /// Bekleme süreleri; testler kısaltır.
    struct Timing: Sendable {
        /// Sözleşmedeki yoklama aralığı.
        var pollInterval: Duration = .seconds(15)
        /// Yoklamadayken akışın yeniden denenme aralığı.
        var streamRetryInterval: Duration = .seconds(60)
        /// Olay getirmeden bundan kısa süren bağlantı akışın çalışmadığı sayılır.
        var minimumStreamDuration: Duration = .seconds(10)
        /// Olay getiren bağlantı kapanınca yeniden bağlanmadan önceki bekleme.
        var reconnectDelay: Duration = .seconds(1)
    }

    static let journeyEvent = "journey"
    static let forecastEvent = "forecast"

    private let client: APIClient
    private let timing: Timing

    public init(client: APIClient) {
        self.init(client: client, timing: Timing())
    }

    init(client: APIClient, timing: Timing) {
        self.client = client
        self.timing = timing
    }

    public func updates(for id: Journey.ID) -> AsyncStream<JourneyUpdate> {
        AsyncStream { continuation in
            let task = Task {
                await LiveSession(id: id, client: client, timing: timing, continuation: continuation).run()
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

/// Bir yolculuğun izlenmesi: akış ve yoklama arasında geçiş.
private struct LiveSession {
    let id: Journey.ID
    let client: APIClient
    let timing: RemoteJourneyLiveUpdates.Timing
    let continuation: AsyncStream<JourneyUpdate>.Continuation
    private let log = Log(.journeys)

    init(
        id: Journey.ID,
        client: APIClient,
        timing: RemoteJourneyLiveUpdates.Timing,
        continuation: AsyncStream<JourneyUpdate>.Continuation
    ) {
        self.id = id
        self.client = client
        self.timing = timing
        self.continuation = continuation
    }

    /// Yolculuk bitene, `404` gelene ya da görev iptal edilene kadar sürer.
    func run() async {
        var lastEventID: String?
        while !Task.isCancelled {
            switch await stream(after: &lastEventID) {
            case .finished: return
            case .reconnect: try? await Task.sleep(for: timing.reconnectDelay)
            case .poll: guard await poll() else { return }
            }
        }
    }

    private enum StreamOutcome {
        /// Yolculuk bitti ya da yok.
        case finished
        /// Bağlantı olay getirdi ve kapandı (5 dakika sınırı); yeniden bağlanılır.
        case reconnect
        /// Akış çalışmıyor; bir süre yoklanır.
        case poll
    }

    private func stream(after lastEventID: inout String?) async -> StreamOutcome {
        let started = ContinuousClock.now
        var received = false
        // Olay getiren bağlantı kapanınca istemci aynı izlemede yeniden bağlanır; olaysız bağlantıda izleme biter.
        let policy = EventStreamPolicy(maxReconnectAttempts: 0, reconnectDelay: timing.reconnectDelay) { event in
            event.event == RemoteJourneyLiveUpdates.journeyEvent && Self.isFinished(event)
        }
        do {
            let events = client.events(JourneyRequests.events(id), resumingAfter: lastEventID, policy: policy)
            for try await event in events {
                received = true
                if let eventID = event.id { lastEventID = eventID }
                if deliver(event) { return .finished }
            }
        } catch let error as APIError where Self.isMissing(error) {
            return .finished
        } catch is CancellationError {
            return .finished
        } catch let error as APIError {
            log.info("Yolculuk akışı açılamadı, yoklanacak: \(error.logSummary)")
            return .poll
        } catch {
            return .poll
        }
        if Task.isCancelled { return .finished }
        return received || ContinuousClock.now - started >= timing.minimumStreamDuration ? .reconnect : .poll
    }

    /// `streamRetryInterval` boyunca yoklar.
    /// - Returns: İzleme sürmeli mi (yolculuk bitmedi ve var).
    private func poll() async -> Bool {
        let until = ContinuousClock.now + timing.streamRetryInterval
        repeat {
            do {
                let detail = try await client.send(JourneyRequests.detail(id))
                if let journey = JourneyMapper.journey(from: detail.journey) {
                    continuation.yield(.journey(journey))
                    if journey.state.isFinished { return false }
                }
                continuation.yield(.forecast(detail.forecast.flatMap(JourneyForecastMapper.forecast(from:))))
            } catch let error as APIError where Self.isMissing(error) {
                return false
            } catch {
                log.info("Yolculuk yoklanamadı: \(error)")
            }
            do {
                try await Task.sleep(for: timing.pollInterval)
            } catch {
                return false
            }
        } while ContinuousClock.now < until
        return true
    }

    /// Olayı Domain'e çevirip verir.
    /// - Returns: Yolculuk bitti mi.
    private func deliver(_ event: ServerSentEvent) -> Bool {
        let data = Data(event.data.utf8)
        switch event.event {
        case RemoteJourneyLiveUpdates.journeyEvent:
            guard let dto = try? APIJSON.decoder().decode(JourneyDTO.self, from: data),
                let journey = JourneyMapper.journey(from: dto)
            else { return false }
            continuation.yield(.journey(journey))
            return journey.state.isFinished
        case RemoteJourneyLiveUpdates.forecastEvent:
            let dto = try? APIJSON.decoder().decode(JourneyForecastDTO.self, from: data)
            continuation.yield(.forecast(dto.flatMap(JourneyForecastMapper.forecast(from:))))
            return false
        default:
            return false
        }
    }

    private static func isFinished(_ event: ServerSentEvent) -> Bool {
        guard let dto = try? APIJSON.decoder().decode(JourneyDTO.self, from: Data(event.data.utf8)) else {
            return false
        }
        return JourneyMapper.journey(from: dto)?.state.isFinished ?? false
    }

    private static func isMissing(_ error: APIError) -> Bool {
        guard case .server(let server) = error else { return false }
        return server.httpStatus == 404
    }
}
