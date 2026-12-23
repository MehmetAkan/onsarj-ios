import Networking
import OnsarjDomain

/// Rıza kayıtları (`GET`/`PUT /me/consents`). Misafir de kaydedebilir; hesaba dönüşünce sunucu kayıtları korur.
public struct RemoteConsentRepository: ConsentRepository {
    private let client: APIClient

    /// - Parameter client: Token kaynağı oturum olan istemci.
    public init(client: APIClient) {
        self.client = client
    }

    public func consents() async throws -> [Consent] {
        do {
            return ConsentMapper.consents(from: try await client.send(AuthRequests.consents))
        } catch APIError.server(let error) where error.httpStatus == 401 {
            throw ConsentRepositoryError.notSignedIn
        }
    }

    public func record(_ document: LegalDocument, accepted: Bool) async throws -> Consent {
        let body = RecordConsentRequestDTO(
            kind: document.kind.rawValue, version: document.version, accepted: accepted)
        let dto: ConsentDTO
        do {
            dto = try await client.send(AuthRequests.recordConsent(body))
        } catch APIError.server(let error) where error.httpStatus == 401 {
            throw ConsentRepositoryError.notSignedIn
        } catch APIError.server(let error) where error.httpStatus == 422 {
            throw ConsentRepositoryError.rejected
        }
        guard let consent = ConsentMapper.consent(from: dto) else { throw ConsentRepositoryError.rejected }
        return consent
    }
}
