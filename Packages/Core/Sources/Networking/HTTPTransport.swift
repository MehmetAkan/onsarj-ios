import Foundation

/// İsteği ağa (veya Debug'da fixture'a) götüren katman. `APIClient` başlıkları, kimliği ve hataları yönetir; taşıyıcı
/// yalnızca isteği gönderip ham yanıtı döner.
public protocol HTTPTransport: Sendable {
    /// Ağ hatalarında `URLError` fırlatır.
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

/// `URLSession` ile gerçek ağ. Oturum varsayılan olarak geçicidir (`ephemeral`): disk önbelleği ve çerez yok; kimlik
/// her istekte başlıkla gider.
public struct URLSessionTransport: HTTPTransport {
    private let session: URLSession

    public init(session: URLSession = URLSession(configuration: .ephemeral)) {
        self.session = session
    }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, http)
    }
}
