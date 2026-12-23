import OnsarjDomain
import Testing

@testable import AuthFeature

@MainActor
@Suite("NameEntryModel")
struct NameEntryModelTests {
    private func model(_ firstName: String = "", _ lastName: String = "") -> NameEntryModel {
        NameEntryModel(firstName: firstName, lastName: lastName) { _ in true }
    }

    @Test("Ad ve soyad kırpılır, tek boşlukla birleşir")
    func joinsTrimmedFields() {
        #expect(model("  Ayşe Nur ", "\tYılmaz\n").fullName == "Ayşe Nur Yılmaz")
    }

    @Test("Kırpıldıktan sonra boş alan geçersizdir", arguments: ["", " ", "\n"])
    func rejectsEmpty(firstName: String) {
        let model = model(firstName, "Yılmaz")
        #expect(model.fullName == nil)
        #expect(!model.canContinue)
    }

    @Test("Tek harf yeterlidir")
    func acceptsSingleLetter() {
        #expect(model(" A ", "B").fullName == "A B")
    }

    @Test(
        "Yalnızca noktalama, rakam ve boşluktan oluşan alan geçersizdir",
        arguments: ["--", "''", "-' -", "12", ". ."]
    )
    func rejectsInputWithoutLetters(lastName: String) {
        #expect(!model("Ayşe", lastName).canContinue)
    }

    @Test("Kesme işareti, tire ve boşluk içeren isimler kabul edilir")
    func acceptsPunctuationInsideNames() {
        #expect(model("Jean-Luc", "O'Connor de la Cruz").fullName == "Jean-Luc O'Connor de la Cruz")
    }

    @Test("Birleşik ad 80 karakteri aşarsa Devam kapanır ve uyarı gösterilir")
    func combinedLimit() {
        let fits = model(String(repeating: "a", count: 40), String(repeating: "b", count: 39))
        #expect(fits.fullName?.count == 80)
        #expect(!fits.isTooLong)

        let tooLong = model(String(repeating: "a", count: 40), String(repeating: "b", count: 40))
        #expect(tooLong.isTooLong)
        #expect(tooLong.fullName == nil)
        #expect(!tooLong.canContinue)
    }

    @Test("Bir alan en fazla 80 karakter alır; fazlası kesilir")
    func limitsFieldLength() {
        let model = model()
        model.updateFirstName(String(repeating: "b", count: 90))
        #expect(model.firstName.count == 80)
    }

    @Test("Kaydetme ad ve soyadı ayrı gönderir; başarısızsa uyarı gösterilir")
    func save() async {
        var saved: [PersonName?] = []
        let failing = NameEntryModel(firstName: " Ayşe Nur", lastName: "Kaya ") { name in
            saved.append(name.normalized)
            return false
        }
        await failing.save()
        #expect(saved == [PersonName(first: "Ayşe Nur", last: "Kaya")])
        #expect(failing.saveFailure != nil)
        #expect(!failing.isSaving)
    }
}
