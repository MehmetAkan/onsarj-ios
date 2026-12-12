import Testing

@testable import OnsarjDomain

@Suite("Hesap: doğrulama kuralları")
struct UserAccountTests {
    @Test(
        "Ad soyad: kırpılmış uzunluk 2…60",
        arguments: [
            ("Ay", true),
            ("  Mehmet Yılmaz  ", true),
            (String(repeating: "a", count: 60), true),
            ("A", false),
            ("   ", false),
            (" A ", false),
            (String(repeating: "a", count: 61), false),
        ]
    )
    func name(_ name: String, isValid: Bool) {
        #expect(UserAccount.isValidName(name) == isValid)
    }

    @Test(
        "E-posta: yerel kısım, tek @ ve alan adında nokta",
        arguments: [
            ("ayse@example.com", true),
            ("  ayse.k@mail.example.com.tr ", true),
            ("a@b.co", true),
            ("ayse", false),
            ("@example.com", false),
            ("ayse@example", false),
            ("ayse@.com", false),
            ("ayse@example.", false),
            ("ayse@example..com", false),
            ("ay se@example.com", false),
            ("ayse@@example.com", false),
            ("ayse@a@example.com", false),
            ("", false),
        ]
    )
    func email(_ email: String, isValid: Bool) {
        #expect(UserAccount.isValidEmail(email) == isValid)
    }
}
