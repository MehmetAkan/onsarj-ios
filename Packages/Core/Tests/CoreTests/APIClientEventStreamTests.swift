import Foundation
import Testing
import os

@testable import Networking

@Suite("APIClient SSE")
struct APIClientEventStreamTests {
    /// Sırayla verilen yanıtları döner ve gelen istekleri saklar; yanıtlar bitince sonuncusu tekrarlanır.
    private final class Script: Sendable {
        private let state: OSAllocatedUnfairLock<(replies: [URLProtocolStub.Reply], requests: [URLRequest])>

        init(_ replies: [URLProtocolStub.Reply]) {
            state = OSAllocatedUnfairLock(initialState: (replies, []))
        }

        var requests: [URLRequest] { state.withLock(\.requests) }

        func reply(to request: URLRequest) -> URLProtocolStub.Reply {
            state.withLock { state in
                state.requests.append(request)
                return state.replies.count > 1 ? state.replies.removeFirst() : state.replies[0]
            }
        }
    }

    private actor Tokens: AccessTokenProviding {
        private(set) var refreshCount = 0
        private var current = "old"

        func accessToken() async -> String? { current }

        func refreshedAccessToken(replacing rejected: String) async throws -> String {
            refreshCount += 1
            current = "new"
            return current
        }
    }

    private static let request = APIRequest<EmptyResponse>(
        method: .get, path: "/plans/{id}/events", pathParameters: ["id": "p1"])
    private static let policy = EventStreamPolicy(maxReconnectAttempts: 2, reconnectDelay: .zero) { event in
        ["completed", "failed", "cancelled"].contains(event.event)
    }

    private static func stream(_ text: String) -> URLProtocolStub.Reply {
        URLProtocolStub.Reply(200, headers: ["Content-Type": "text/event-stream"], json: text)
    }

    private func client(_ script: Script, tokens: (any AccessTokenProviding)? = nil) throws -> APIClient {
        let url = try URLProtocolStub.register { script.reply(to: $0) }
        return APIClient(
            configuration: APIConfiguration(baseURL: url, userAgent: "Onsarj/test"),
            transport: URLSessionTransport(session: URLProtocolStub.session()), tokens: tokens)
    }

    private func collect(
        _ api: APIClient, resumingAfter lastEventID: String? = nil
    ) async throws -> [ServerSentEvent] {
        var events: [ServerSentEvent] = []
        for try await event in api.events(Self.request, resumingAfter: lastEventID, policy: Self.policy) {
            events.append(event)
        }
        return events
    }

    @Test("Accept, Last-Event-ID ve yol; uç olayla akış biter")
    func headersAndTerminal() async throws {
        let script = Script([Self.stream("id: 4\nevent: stage\ndata: {}\n\nid: 5\nevent: completed\ndata: {}\n\n")])
        let events = try await collect(try client(script), resumingAfter: "3")
        #expect(events.map(\.event) == ["stage", "completed"])
        let request = try #require(script.requests.first)
        #expect(request.value(forHTTPHeaderField: "Accept") == "text/event-stream")
        #expect(request.value(forHTTPHeaderField: "Last-Event-ID") == "3")
        #expect(request.url?.path() == "/v1/plans/p1/events")
        #expect(script.requests.count == 1)
    }

    @Test("Uç olaydan sonra gelen olaylar yok sayılır")
    func ignoresAfterTerminal() async throws {
        let text = "id: 3\nevent: cancelled\ndata: {}\n\nid: 4\nevent: stage\ndata: {}\n\n"
        let events = try await collect(try client(Script([Self.stream(text)])))
        #expect(events.map(\.id) == ["3"])
    }

    @Test("Uç olaysız kapanan akış son id ile yeniden açılır")
    func reconnectsWithLastEventID() async throws {
        let script = Script([
            Self.stream(": ping\nid: 1\nevent: queued\ndata: {}\n\n"),
            Self.stream("id: 2\nevent: completed\ndata: {}\n\n"),
        ])
        let events = try await collect(try client(script))
        #expect(events.map(\.id) == ["1", "2"])
        #expect(script.requests.map { $0.value(forHTTPHeaderField: "Last-Event-ID") } == [nil, "1"])
    }

    @Test("Olay getirmeyen bağlantılar sınırı aşınca akış uç olaysız biter")
    func stopsAfterIdleReconnects() async throws {
        let script = Script([Self.stream("id: 1\nevent: queued\ndata: {}\n\n"), Self.stream(": ping\n")])
        let events = try await collect(try client(script))
        #expect(events.map(\.id) == ["1"])
        #expect(script.requests.count == 4)
        #expect(script.requests.last?.value(forHTTPHeaderField: "Last-Event-ID") == "1")
    }

    @Test("2xx dışı yanıt APIError olarak fırlatılır ve yeniden denenmez")
    func serverErrorIsThrown() async throws {
        let body = #"{"error":{"code":"plan_expired","message":"x","request_id":"r"}}"#
        let script = Script([URLProtocolStub.Reply(410, headers: ["X-Request-ID": "req-410"], json: body)])
        let error = await #expect(throws: APIError.self) { try await collect(try client(script)) }
        guard case .server(let server) = error else {
            Issue.record("server hatası bekleniyordu")
            return
        }
        #expect(server.code.rawValue == "plan_expired")
        #expect(server.requestID == "req-410")
        #expect(script.requests.count == 1)
    }

    @Test("401 invalid_token'da token bir kez yenilenir ve akış yeni token'la açılır")
    func refreshesToken() async throws {
        let rejected = #"{"error":{"code":"invalid_token","message":"x","request_id":"r"}}"#
        let script = Script([
            URLProtocolStub.Reply(401, json: rejected), Self.stream("id: 1\nevent: completed\ndata: {}\n\n"),
        ])
        let tokens = Tokens()
        let events = try await collect(try client(script, tokens: tokens))
        #expect(events.count == 1)
        #expect(await tokens.refreshCount == 1)
        #expect(script.requests.map { $0.value(forHTTPHeaderField: "Authorization") } == ["Bearer old", "Bearer new"])
    }

    @Test("FixtureTransport: eventStream yanıtı APIClient'ten olaylar olarak gelir")
    func fixtureEventStream() async throws {
        let events = [
            ServerSentEvent(id: "1", event: "queued", data: #"{"job_status":"queued"}"#),
            ServerSentEvent(id: "2", event: "completed", data: "a\nb"),
        ]
        let transport = FixtureTransport(routes: [
            .init(.get, "/plans/{id}/events") { _ in .eventStream(events) }
        ])
        let api = APIClient(configuration: FixtureTransport.configuration, transport: transport)
        #expect(try await collect(api) == events)
    }
}
