import Foundation
import os

/// Testlerde ağı taklit eder: istekler gerçek ağa çıkmaz, kayıtlı işleyiciye gider.
///
/// Her test kendi ana makine adını alır (`register`), böylece paralel koşan testlerin işleyicileri karışmaz.
final class URLProtocolStub: URLProtocol {
    struct Reply: Sendable {
        let status: Int
        let headers: [String: String]
        let body: Data

        init(_ status: Int, headers: [String: String] = [:], json: String = "") {
            self.status = status
            self.headers = headers
            body = Data(json.utf8)
        }
    }

    typealias Handler = @Sendable (URLRequest) throws -> Reply

    private static let handlers = OSAllocatedUnfairLock<[String: Handler]>(initialState: [:])

    /// İşleyiciyi benzersiz bir ana makineye bağlar ve sürüm önekli kök adresi döner.
    static func register(_ handler: @escaping Handler) throws -> URL {
        let host = "stub-\(UUID().uuidString.lowercased()).test"
        guard let url = URL(string: "https://\(host)/v1") else { throw URLError(.badURL) }
        handlers.withLock { $0[host] = handler }
        return url
    }

    /// Bu taklidi kullanan, önbelleksiz oturum.
    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }

    /// İstek gövdesi; `URLProtocol` gövdeyi akış olarak verir.
    static func body(of request: URLRequest) -> Data {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return Data() }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 1024)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            guard count > 0 else { break }
            data.append(buffer, count: count)
        }
        return data
    }

    override static func canInit(with request: URLRequest) -> Bool {
        guard let host = request.url?.host() else { return false }
        return handlers.withLock { $0[host] != nil }
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url, let host = url.host(), let handler = Self.handlers.withLock({ $0[host] }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        do {
            let reply = try handler(request)
            guard
                let response = HTTPURLResponse(
                    url: url, statusCode: reply.status, httpVersion: "HTTP/1.1", headerFields: reply.headers)
            else { throw URLError(.badServerResponse) }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: reply.body)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
