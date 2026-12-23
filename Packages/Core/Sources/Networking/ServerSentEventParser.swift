import Foundation

/// `text/event-stream` gövdesini parça parça okuyup olaylara çeviren ayrıştırıcı (WHATWG HTML "Server-sent events",
/// "Interpreting an event stream").
///
/// - Satır sonu `\n`, `\r\n` ya da `\r`'dir; parça sınırı satırın ya da `\r\n`'in ortasına düşebilir.
/// - `:` ile başlayan satır yorumdur (ör. `: ping`) ve yok sayılır.
/// - Olay boş satırla gönderilir; `data` satırı olmayan olay gönderilmez.
/// - `id` sonraki olaylara da taşınır; `retry` ve tanınmayan alanlar yok sayılır.
/// - Gövde boş satırsız biterse yarım kalan olay gönderilmez.
/// - UTF-8 olmayan satır yok sayılır.
struct ServerSentEventParser {
    private static let lineFeed = UInt8(ascii: "\n")
    private static let carriageReturn = UInt8(ascii: "\r")
    private static let colon = UInt8(ascii: ":")

    private var line: [UInt8] = []
    private var previousWasCarriageReturn = false
    private var dataLines: [String] = []
    private var eventName = ""
    private var lastEventID: String?

    /// Parçadaki baytları okur; tamamlanan olayları sırayla döner.
    mutating func consume(_ bytes: some Sequence<UInt8>) -> [ServerSentEvent] {
        var events: [ServerSentEvent] = []
        for byte in bytes {
            if previousWasCarriageReturn, byte == Self.lineFeed {
                previousWasCarriageReturn = false
                continue
            }
            previousWasCarriageReturn = byte == Self.carriageReturn
            if byte == Self.lineFeed || byte == Self.carriageReturn {
                if let event = endLine() {
                    events.append(event)
                }
            } else {
                line.append(byte)
            }
        }
        return events
    }

    /// Biten satırı işler; boş satırsa biriken olayı döner.
    private mutating func endLine() -> ServerSentEvent? {
        defer { line.removeAll(keepingCapacity: true) }
        guard !line.isEmpty else { return dispatch() }
        guard line.first != Self.colon else { return nil }
        guard let text = String(bytes: line, encoding: .utf8) else { return nil }
        let (field, value) = Self.field(text)
        switch field {
        case "event":
            eventName = value
        case "data":
            dataLines.append(value)
        case "id" where !value.contains("\u{0}"):
            lastEventID = value.isEmpty ? nil : value
        default:
            break
        }
        return nil
    }

    private mutating func dispatch() -> ServerSentEvent? {
        defer {
            dataLines.removeAll()
            eventName = ""
        }
        guard !dataLines.isEmpty else { return nil }
        return ServerSentEvent(
            id: lastEventID, event: eventName.isEmpty ? ServerSentEvent.defaultEventName : eventName,
            data: dataLines.joined(separator: "\n"))
    }

    /// "alan: değer" → (alan, değer); değerin başındaki tek boşluk atılır. İki nokta yoksa satırın tamamı alandır.
    private static func field(_ text: String) -> (String, String) {
        guard let colon = text.firstIndex(of: ":") else { return (text, "") }
        var value = text[text.index(after: colon)...]
        if value.first == " " {
            value = value.dropFirst()
        }
        return (String(text[..<colon]), String(value))
    }
}
