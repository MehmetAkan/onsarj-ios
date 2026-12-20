import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import AuthService

@Suite("Rıza deposu")
struct ConsentRepositoryTests {
    private static let terms = LegalDocument(kind: .terms, version: "2026-11", url: URL(fileURLWithPath: "/terms"))

    private struct Context {
        let harness: AuthHarness
        let repository: RemoteConsentRepository
    }

    private static func context(_ route: @escaping AuthStub.Route) async throws -> Context {
        let store = InMemorySessionStore(AuthStub.stored("r", kind: .registered))
        let harness = try AuthHarness(store: store, route: route)
        await harness.manager.start()
        return Context(harness: harness, repository: RemoteConsentRepository(client: harness.api))
    }

    @Test("Kayıtlar Consent şemasından eşlenir; tanınmayan tür atlanır")
    func listMapping() async throws {
        let json = """
            {"consents":[
              {"kind":"terms","version":"2026-11","accepted":true,"recorded_at":"2026-12-12T10:30:00Z"},
              {"kind":"cookies","version":"1","accepted":true,"recorded_at":"2026-12-12T10:30:00Z"}]}
            """
        let context = try await Self.context { _, _ in URLProtocolStub.Reply(200, json: json) }
        let consents = try await context.repository.consents()
        #expect(consents.map(\.kind) == [.terms])
        #expect(consents.first?.version == "2026-11")
        #expect(consents.first?.accepted == true)
    }

    @Test("Karar tür, sürüm ve kabulle PUT edilir")
    func record() async throws {
        let reply = #"{"kind":"terms","version":"2026-11","accepted":true,"recorded_at":"2026-12-12T10:30:00Z"}"#
        let context = try await Self.context { _, request in
            #expect(request.httpMethod == "PUT")
            return URLProtocolStub.Reply(200, json: reply)
        }
        let consent = try await context.repository.record(Self.terms, accepted: true)
        #expect(consent.kind == .terms)
        let body = context.harness.object(of: "/me/consents")
        #expect(body["kind"] as? String == "terms")
        #expect(body["version"] as? String == "2026-11")
        #expect(body["accepted"] as? Bool == true)
    }

    @Test("422 reddedildi olarak döner")
    func rejected() async throws {
        let context = try await Self.context { _, _ in AuthStub.error(422, "validation_failed") }
        await #expect(throws: ConsentRepositoryError.rejected) {
            try await context.repository.record(Self.terms, accepted: true)
        }
    }
}
