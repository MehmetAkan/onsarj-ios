import OnsarjDomain
import Testing

@Suite("PersonName")
struct PersonNameTests {
    @Test("Ad ve soyad tek boşlukla, kırpılarak birleşir")
    func joins() {
        #expect(PersonName(first: "  Mehmet ", last: " Yılmaz ").fullName == "Mehmet Yılmaz")
    }

    @Test("Harf içermeyen ya da boş alan geçersiz")
    func rejectsEmptyOrLetterless() {
        #expect(PersonName(first: "Mehmet", last: "").fullName == nil)
        #expect(PersonName(first: "-", last: "Yılmaz").fullName == nil)
    }

    @Test("Kesme işareti ve tire geçerli")
    func acceptsPunctuation() {
        #expect(PersonName(first: "Jean-Luc", last: "O'Neil").fullName == "Jean-Luc O'Neil")
    }

    @Test("Birleşik ad sınırı aşarsa geçersiz")
    func rejectsTooLong() {
        let name = PersonName(first: String(repeating: "a", count: 40), last: String(repeating: "b", count: 40))
        #expect(name.isTooLong)
        #expect(name.fullName == nil)
    }

    @Test("Kayıtlı ad: son kelime soyad, öncesi ad")
    func splits() {
        #expect(PersonName(fullName: "Mehmet Ali Yılmaz") == PersonName(first: "Mehmet Ali", last: "Yılmaz"))
        #expect(PersonName(fullName: "Mehmet") == PersonName(first: "Mehmet", last: ""))
        #expect(PersonName(fullName: nil) == PersonName(first: "", last: ""))
        #expect(PersonName(fullName: "  Ayşe   Kaya ") == PersonName(first: "Ayşe", last: "Kaya"))
    }
}
