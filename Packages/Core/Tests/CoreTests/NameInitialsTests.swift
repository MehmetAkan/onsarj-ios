import Foundation
import OnsarjCore
import Testing

@Suite("Ad: baş harfler")
struct NameInitialsTests {
    private static let turkish = Locale(identifier: "tr_TR")

    @Test(
        "İlk ve son kelimenin ilk harfi; tek kelimede tek harf; Türkçe büyük harf",
        arguments: [
            ("Mehmet Yılmaz", "MY"),
            ("ayşe nur kaya", "AK"),
            ("  Deniz  ", "D"),
            ("ilker ışık", "İI"),
            ("ırmak", "I"),
            ("", ""),
        ]
    )
    func initials(_ name: String, expected: String) {
        #expect(NameInitials.initials(of: name, locale: Self.turkish) == expected)
    }

    @Test("İngilizcede i harfi noktasız büyür")
    func englishUppercase() {
        #expect(NameInitials.initials(of: "ilker", locale: Locale(identifier: "en_US")) == "I")
    }
}
