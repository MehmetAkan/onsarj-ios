import Networking
import OnsarjCore
import OnsarjDomain

/// İstasyon uç noktalarının ortak gönderimi: `404` `StationRepositoryError.stationNotFound` olur; diğer hatalar olduğu
/// gibi fırlatılır (ekranlar kendi hata durumunu gösterir). Başarısız isteğin özeti, `X-Request-ID`'si ve sunucunun
/// `message` alanı yalnızca günlüğe yazılır.
enum StationRequestSender {
    private static let log = Log(.stations)

    static func send<Response>(_ request: APIRequest<Response>, with client: APIClient) async throws -> Response {
        do {
            return try await client.send(request)
        } catch let error as APIError {
            if case .server(let server) = error, server.httpStatus == 404 {
                throw StationRepositoryError.stationNotFound
            }
            if case .server(let server) = error {
                log.notice("İstasyon isteği başarısız: \(error.logSummary) · \(server.message)")
            } else {
                log.notice("İstasyon isteği başarısız: \(error.logSummary).")
            }
            throw error
        }
    }
}
