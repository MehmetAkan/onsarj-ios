/// Bir Server-Sent Events olayı (`text/event-stream`, WHATWG HTML "Server-sent events").
///
/// `id`, olayın ait olduğu sıra numarasıdır: akışta en son görülen `id` alanıdır ve yeniden bağlanırken
/// `Last-Event-ID` başlığıyla gönderilir. `event` adı verilmeyen olay `message`'dır.
public struct ServerSentEvent: Sendable, Equatable {
    /// Adı verilmeyen olayın adı.
    public static let defaultEventName = "message"

    public let id: String?
    public let event: String
    /// Olayın verisi; birden çok `data` satırı `\n` ile birleşir.
    public let data: String

    public init(id: String?, event: String = Self.defaultEventName, data: String) {
        self.id = id
        self.event = event
        self.data = data
    }
}
