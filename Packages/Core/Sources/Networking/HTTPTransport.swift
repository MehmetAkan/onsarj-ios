import Foundation

/// İsteği ağa (veya Debug'da fixture'a) götüren katman. `APIClient` başlıkları, kimliği ve hataları yönetir; taşıyıcı
/// yalnızca isteği gönderip ham yanıtı döner.
public protocol HTTPTransport: Sendable {
    /// Ağ hatalarında `URLError` fırlatır.
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)

    /// Yanıtı bekler ve gövdeyi geldikçe parça parça verir (SSE, `text/event-stream`). Ağ hatalarında `URLError`
    /// fırlatır; gövde akışı da `URLError` ile bitebilir. Akışın tüketicisi bırakınca istek iptal edilir.
    func stream(_ request: URLRequest) async throws -> (HTTPURLResponse, AsyncThrowingStream<Data, any Error>)
}

extension HTTPTransport {
    /// Gövdenin tamamını `send` ile alıp tek parça verir; Debug fixture'ı gibi bütün yanıt döndüren taşıyıcılar için.
    public func stream(_ request: URLRequest) async throws -> (HTTPURLResponse, AsyncThrowingStream<Data, any Error>) {
        let (data, response) = try await send(request)
        let body = AsyncThrowingStream<Data, any Error> { continuation in
            if !data.isEmpty {
                continuation.yield(data)
            }
            continuation.finish()
        }
        return (response, body)
    }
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

    /// Gövdeyi satır satır (her `\n`'de bir parça) verir; SSE olayları beklemeden ayrıştırıcıya ulaşır.
    public func stream(_ request: URLRequest) async throws -> (HTTPURLResponse, AsyncThrowingStream<Data, any Error>) {
        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        let body = AsyncThrowingStream<Data, any Error> { continuation in
            let task = Task {
                do {
                    var chunk = Data()
                    for try await byte in bytes {
                        chunk.append(byte)
                        if byte == UInt8(ascii: "\n") {
                            continuation.yield(chunk)
                            chunk = Data()
                        }
                    }
                    if !chunk.isEmpty {
                        continuation.yield(chunk)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
        return (http, body)
    }
}
