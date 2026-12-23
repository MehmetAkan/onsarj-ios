import Testing

@testable import Networking

@Suite("ServerSentEventParser")
struct ServerSentEventParserTests {
    private func parse(_ chunks: [String]) -> [ServerSentEvent] {
        var parser = ServerSentEventParser()
        return chunks.flatMap { parser.consume(Array($0.utf8)) }
    }

    @Test("id, event ve data okunur; yorum satırı yok sayılır")
    func readsFields() {
        let events = parse([": ping\nid: 1\nevent: queued\ndata: {\"job_status\":\"queued\"}\n\n"])
        #expect(events == [ServerSentEvent(id: "1", event: "queued", data: #"{"job_status":"queued"}"#)])
    }

    @Test("Birden çok data satırı \\n ile birleşir; adsız olay message'dır")
    func joinsDataLines() {
        #expect(parse(["data: a\ndata: b\n\n"]) == [ServerSentEvent(id: nil, event: "message", data: "a\nb")])
    }

    @Test("Satır sonu \\r\\n ve \\r de kabul edilir", arguments: ["\r\n", "\r"])
    func lineEndings(_ newline: String) {
        let text = ["id: 7", "event: stage", "data: x", "", ""].joined(separator: newline)
        #expect(parse([text]) == [ServerSentEvent(id: "7", event: "stage", data: "x")])
    }

    @Test("Parça sınırı satırın ve \\r\\n'in ortasına düşebilir")
    func splitChunks() {
        let events = parse(["id: 1\r", "\nev", "ent: sta", "ge\r\ndata: {\"a\"", ":1}\r\n", "\r\n"])
        #expect(events == [ServerSentEvent(id: "1", event: "stage", data: #"{"a":1}"#)])
    }

    @Test("id sonraki olaylara taşınır; boş id sıfırlar")
    func carriesID() {
        let events = parse(["id: 3\ndata: a\n\ndata: b\n\nid:\ndata: c\n\n"])
        #expect(events.map(\.id) == ["3", "3", nil])
    }

    @Test("data'sız olay gönderilmez; olay adı sonraki olaya taşınmaz")
    func dropsEventWithoutData() {
        #expect(parse(["event: completed\n\ndata: x\n\n"]) == [ServerSentEvent(id: nil, data: "x")])
    }

    @Test("İki noktadan sonra boşluk yoksa değer olduğu gibi alınır; yalnızca tek boşluk atılır")
    func valueSpacing() {
        #expect(parse(["data:x\n\ndata:  y\n\n"]).map(\.data) == ["x", " y"])
    }

    @Test("İki noktasız alan değersizdir; retry ve tanınmayan alanlar yok sayılır")
    func fieldWithoutColon() {
        #expect(parse(["retry: 1000\nfoo: bar\ndata\n\n"]) == [ServerSentEvent(id: nil, data: "")])
    }

    @Test("Boş satırsız biten yarım olay gönderilmez")
    func incompleteEvent() {
        #expect(parse(["data: a\n\ndata: b\n"]).map(\.data) == ["a"])
    }
}
