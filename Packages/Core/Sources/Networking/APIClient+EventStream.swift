import Foundation

extension APIClient {
    /// SSE akışını (`text/event-stream`) izler: başlıklar, kimlik ve `401 invalid_token` yenilemesi `send` ile
    /// aynıdır; `Accept: text/event-stream` ve varsa `Last-Event-ID` eklenir.
    ///
    /// Olaylar geldikleri sırayla verilir. `policy.isTerminal` olayından sonra akış biter. Uç olaysız kapanan ya da
    /// kopan bağlantı `EventStreamPolicy`'deki kurala göre yeniden açılır. `2xx` dışı yanıt `APIError` olarak
    /// fırlatılır (yeniden denenmez). Akışı tüketen görev iptal edilince bağlantı kapanır.
    ///
    /// - Parameters:
    ///   - request: `GET` isteği (ör. `/plans/{id}/events`); yanıt tipi kullanılmaz.
    ///   - lastEventID: Önceden alınan son olayın `id`'si; verilirse ondan sonraki olaylar gelir.
    public func events(
        _ request: APIRequest<EmptyResponse>,
        resumingAfter lastEventID: String? = nil,
        policy: EventStreamPolicy
    ) -> AsyncThrowingStream<ServerSentEvent, any Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await follow(request, from: lastEventID, policy: policy, into: continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Uç olay gelene ya da deneme hakkı bitene kadar bağlanır.
    private func follow(
        _ request: APIRequest<EmptyResponse>,
        from lastEventID: String?,
        policy: EventStreamPolicy,
        into continuation: AsyncThrowingStream<ServerSentEvent, any Error>.Continuation
    ) async throws {
        var progress = EventStreamProgress(lastEventID: lastEventID)
        var idleAttempts = 0
        while true {
            progress.receivedEvents = false
            var failure: APIError?
            do {
                try await connect(request, progress: &progress, policy: policy, into: continuation)
            } catch let error as APIError where error.allowsReconnect {
                failure = error
            }
            if progress.terminated { return }
            idleAttempts = progress.receivedEvents ? 0 : idleAttempts + 1
            guard idleAttempts <= policy.maxReconnectAttempts else {
                if let failure { throw failure }
                log.info("\(Self.endpoint(request)) akışı uç olaysız bitti")
                return
            }
            log.info("\(Self.endpoint(request)) akışına yeniden bağlanılıyor (\(idleAttempts))")
            try await Task.sleep(for: policy.reconnectDelay)
        }
    }

    /// Tek bağlantı: olayları verir, `progress`'i günceller; uç olayda döner.
    private func connect(
        _ request: APIRequest<EmptyResponse>,
        progress: inout EventStreamProgress,
        policy: EventStreamPolicy,
        into continuation: AsyncThrowingStream<ServerSentEvent, any Error>.Continuation
    ) async throws {
        let body = try await openEventStream(request, lastEventID: progress.lastEventID)
        var parser = ServerSentEventParser()
        do {
            for try await chunk in body {
                for event in parser.consume(chunk) {
                    progress.receivedEvents = true
                    if let id = event.id {
                        progress.lastEventID = id
                    }
                    continuation.yield(event)
                    if policy.isTerminal(event) {
                        progress.terminated = true
                        return
                    }
                }
            }
        } catch let error as URLError {
            throw Self.apiError(from: error)
        }
    }

    /// Akışı açar; `401 invalid_token`'da token'ı bir kez yenileyip yeniden açar.
    private func openEventStream(
        _ request: APIRequest<EmptyResponse>, lastEventID: String?
    ) async throws -> AsyncThrowingStream<Data, any Error> {
        guard let baseURL = configuration.baseURL else { throw APIError.configurationMissing }
        let token = request.requiresAuthorization ? await tokens?.accessToken() : nil
        do {
            return try await openEventStream(request, baseURL: baseURL, token: token, lastEventID: lastEventID)
        } catch APIError.server(let rejection) where rejection.httpStatus == 401 && rejection.code == .invalidToken {
            let fresh = try await refreshedToken(replacing: token, after: rejection)
            return try await openEventStream(request, baseURL: baseURL, token: fresh, lastEventID: lastEventID)
        }
    }

    private func openEventStream(
        _ request: APIRequest<EmptyResponse>, baseURL: URL, token: String?, lastEventID: String?
    ) async throws -> AsyncThrowingStream<Data, any Error> {
        var urlRequest = try makeURLRequest(request, baseURL: baseURL, token: token)
        urlRequest.setValue(Self.eventStreamContentType, forHTTPHeaderField: "Accept")
        if let lastEventID {
            urlRequest.setValue(lastEventID, forHTTPHeaderField: Self.lastEventIDHeader)
        }
        let start = ContinuousClock.now
        let (response, body) = try await openStream(urlRequest)
        let requestID = response.value(forHTTPHeaderField: Self.requestIDHeader)
        log.info(Self.summary(request, status: response.statusCode, duration: .now - start, requestID: requestID))
        guard (200..<300).contains(response.statusCode) else {
            var data = Data()
            do {
                for try await chunk in body {
                    data.append(chunk)
                }
            } catch let error as URLError {
                throw Self.apiError(from: error)
            }
            throw failure(from: data, response: response, requestID: requestID)
        }
        return body
    }

    /// Taşıyıcıda akışı açar; `URLError`'ı `APIError`'a çevirir.
    private func openStream(
        _ request: URLRequest
    ) async throws -> (HTTPURLResponse, AsyncThrowingStream<Data, any Error>) {
        do {
            return try await transport.stream(request)
        } catch let error as URLError {
            throw Self.apiError(from: error)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw APIError.transport(code: URLError.Code.unknown.rawValue)
        }
    }

    static let eventStreamContentType = "text/event-stream"
    static let lastEventIDHeader = "Last-Event-ID"
}

/// Bir izlemenin durumu; bağlantı koparsa da korunur.
private struct EventStreamProgress {
    var lastEventID: String?
    var receivedEvents = false
    var terminated = false
}

extension APIError {
    /// Bağlantı sorunu: akış yeniden açılabilir. Sunucunun hata yanıtları yeniden denenmez.
    fileprivate var allowsReconnect: Bool {
        switch self {
        case .offline, .timedOut, .transport: true
        case .configurationMissing, .server, .undecodable: false
        }
    }
}
