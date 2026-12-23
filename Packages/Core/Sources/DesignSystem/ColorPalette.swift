import SwiftUI

/// Ham renk paleti (primitive layer).
///
/// Bu katman tasarım sisteminin birinci katmanıdır: sabit, temadan bağımsız renk
/// basamakları. Açık ve koyu temada aynı değerleri taşır.
///
/// Ekranlar renk ihtiyacını normalde ikinci katmandan, yani anlamsal token'lardan
/// karşılar (`backgroundPrimary`, `actionPrimary` gibi). Ham basamağa doğrudan
/// başvurmak istisnadır; tekrar eden bir kullanım görürseniz o renk anlamsal
/// bir token olmayı hak ediyor demektir.
///
/// Ölçek Tailwind'in 50–950 basamaklandırmasını izler ve OKLCH uzayında
/// algısal olarak eşit aralıklıdır.
public enum Palette {

    // MARK: - Gray

    /// Gray — soğuk gri (H≈286). 100, 200, 300 ve 950 marka tarafından verildi,
    /// ara basamaklar OKLCH uzayında türetildi.
    public static let gray50 = Color(hex: 0xFAFAFB)
    public static let gray100 = Color(hex: 0xF5F5F6)
    public static let gray200 = Color(hex: 0xE6E6EA)
    public static let gray300 = Color(hex: 0xC3C3CD)
    public static let gray400 = Color(hex: 0xA4A4B0)
    public static let gray500 = Color(hex: 0x838491)
    public static let gray600 = Color(hex: 0x646573)
    public static let gray700 = Color(hex: 0x464857)
    public static let gray800 = Color(hex: 0x2A2D3C)
    public static let gray900 = Color(hex: 0x141726)
    public static let gray950 = Color(hex: 0x050715)

    // MARK: - Ink

    /// Koyu tema yüzey merdiveni — siyahtan yukarı doğru.
    ///
    /// Gri ailesinden ayrıdır çünkü koyu tema saf siyahla (`#000000`) başlar ve
    /// bu, gri ölçeğinin en koyu basamağının (`gray950`) altında kalır. Ayrıca
    /// marka koyusu `gray950` hafif mor tonludur; koyu temanın geniş yüzeylerinde
    /// bu ton istenmez.
    ///
    /// Mantık yükselme (elevation) üzerinedir: bir öğe kullanıcıya ne kadar
    /// yakınsa o kadar açıktır. Arka plan en koyu, üzerine gelen her katman bir
    /// basamak açılır.
    ///
    /// Renk tonu açık temadaki gri ailesiyle aynıdır (H≈286), bu yüzden iki tema
    /// arasında geçiş yaparken renk sıcaklığı kaymaz.
    public static let ink0 = Color(hex: 0x000000)
    public static let ink1 = Color(hex: 0x1C1C1E)
    public static let ink2 = Color(hex: 0x2A2A2D)
    public static let ink3 = Color(hex: 0x3A3A3E)
    public static let ink4 = Color(hex: 0x5A5A5F)
    public static let ink5 = Color(hex: 0x8D8D95)

    // MARK: - Green

    /// Green — marka rengi. 500 basamağı logo yeşilidir (#4BBC17).
    public static let green50 = Color(hex: 0xEBF8E8)
    public static let green100 = Color(hex: 0xD5F1CD)
    public static let green200 = Color(hex: 0xB3E6A4)
    public static let green300 = Color(hex: 0x8AD773)
    public static let green400 = Color(hex: 0x69CB48)
    public static let green500 = Color(hex: 0x4BBC17)
    public static let green600 = Color(hex: 0x34A000)
    public static let green700 = Color(hex: 0x258000)
    public static let green800 = Color(hex: 0x196400)
    public static let green900 = Color(hex: 0x125000)
    public static let green950 = Color(hex: 0x053000)

    // MARK: - Red

    /// Red — Tailwind v4 (OKLCH tanımlarından çevrildi).
    public static let red50 = Color(hex: 0xFEF2F2)
    public static let red100 = Color(hex: 0xFFE2E2)
    public static let red200 = Color(hex: 0xFFC9C9)
    public static let red300 = Color(hex: 0xFFA2A2)
    public static let red400 = Color(hex: 0xFF6467)
    public static let red500 = Color(hex: 0xFB2C36)
    public static let red600 = Color(hex: 0xE7000B)
    public static let red700 = Color(hex: 0xC10007)
    public static let red800 = Color(hex: 0x9F0712)
    public static let red900 = Color(hex: 0x82181A)
    public static let red950 = Color(hex: 0x460809)

    // MARK: - Yellow

    /// Yellow — Tailwind v4.
    public static let yellow50 = Color(hex: 0xFEFCE8)
    public static let yellow100 = Color(hex: 0xFEF9C2)
    public static let yellow200 = Color(hex: 0xFFF085)
    public static let yellow300 = Color(hex: 0xFFDF20)
    public static let yellow400 = Color(hex: 0xFDC700)
    public static let yellow500 = Color(hex: 0xF0B100)
    public static let yellow600 = Color(hex: 0xD08700)
    public static let yellow700 = Color(hex: 0xA65F00)
    public static let yellow800 = Color(hex: 0x894B00)
    public static let yellow900 = Color(hex: 0x733E0A)
    public static let yellow950 = Color(hex: 0x432004)

    // MARK: - Amber

    /// Amber — turuncuya çalan sarı. Harita pinindeki "kısmen dolu" müsaitliği taşır.
    public static let amber50 = Color(hex: 0xFFFBEB)
    public static let amber100 = Color(hex: 0xFEF3C6)
    public static let amber200 = Color(hex: 0xFEE685)
    public static let amber300 = Color(hex: 0xFFD230)
    public static let amber400 = Color(hex: 0xFFB900)
    public static let amber500 = Color(hex: 0xFE9A00)
    public static let amber600 = Color(hex: 0xE17100)
    public static let amber700 = Color(hex: 0xBB4D00)
    public static let amber800 = Color(hex: 0x973C00)
    public static let amber900 = Color(hex: 0x7B3306)
    public static let amber950 = Color(hex: 0x461901)

    // MARK: - Blue

    /// Blue — Tailwind v4.
    public static let blue50 = Color(hex: 0xEFF6FF)
    public static let blue100 = Color(hex: 0xDBEAFE)
    public static let blue200 = Color(hex: 0xBEDBFF)
    public static let blue300 = Color(hex: 0x8EC5FF)
    public static let blue400 = Color(hex: 0x51A2FF)
    public static let blue500 = Color(hex: 0x2B7FFF)
    public static let blue600 = Color(hex: 0x155DFC)
    public static let blue700 = Color(hex: 0x1447E6)
    public static let blue800 = Color(hex: 0x193CB8)
    public static let blue900 = Color(hex: 0x1C398E)
    public static let blue950 = Color(hex: 0x162456)

    // MARK: - Indigo

    /// Indigo — Tailwind v4.
    public static let indigo50 = Color(hex: 0xEEF2FF)
    public static let indigo100 = Color(hex: 0xE0E7FF)
    public static let indigo200 = Color(hex: 0xC6D2FF)
    public static let indigo300 = Color(hex: 0xA3B3FF)
    public static let indigo400 = Color(hex: 0x7C86FF)
    public static let indigo500 = Color(hex: 0x615FFF)
    public static let indigo600 = Color(hex: 0x4F39F6)
    public static let indigo700 = Color(hex: 0x432DD7)
    public static let indigo800 = Color(hex: 0x372AAC)
    public static let indigo900 = Color(hex: 0x312C85)
    public static let indigo950 = Color(hex: 0x1E1A4D)

    // MARK: - Violet

    /// Violet — Tailwind v4.
    public static let violet50 = Color(hex: 0xF5F3FF)
    public static let violet100 = Color(hex: 0xEDE9FE)
    public static let violet200 = Color(hex: 0xDDD6FF)
    public static let violet300 = Color(hex: 0xC4B4FF)
    public static let violet400 = Color(hex: 0xA684FF)
    public static let violet500 = Color(hex: 0x8E51FF)
    public static let violet600 = Color(hex: 0x7F22FE)
    public static let violet700 = Color(hex: 0x7008E7)
    public static let violet800 = Color(hex: 0x5D0EC0)
    public static let violet900 = Color(hex: 0x4D179A)
    public static let violet950 = Color(hex: 0x2F0D68)

    // MARK: - Purple

    /// Purple — Tailwind v4.
    public static let purple50 = Color(hex: 0xFAF5FF)
    public static let purple100 = Color(hex: 0xF3E8FF)
    public static let purple200 = Color(hex: 0xE9D4FF)
    public static let purple300 = Color(hex: 0xDAB2FF)
    public static let purple400 = Color(hex: 0xC27AFF)
    public static let purple500 = Color(hex: 0xAD46FF)
    public static let purple600 = Color(hex: 0x9810FA)
    public static let purple700 = Color(hex: 0x8200DB)
    public static let purple800 = Color(hex: 0x6E11B0)
    public static let purple900 = Color(hex: 0x59168B)
    public static let purple950 = Color(hex: 0x3C0366)

    // MARK: - Uygulama simgesi

    /// Uygulama simgesindeki yeşil parçaların renk geçişi (`onsarj-icon-color.svg`, proje sahibi). Yeşil ölçeğinden
    /// daha doygun olduğu için ayrı tutulur; yalnızca simgenin çizildiği yerlerde kullanılır.
    public static let iconGreenTop = Color(hex: 0x69E71A)
    public static let iconGreenBottom = Color(hex: 0x34900A)
}

extension Color {

    /// 0xRRGGBB biçiminde bir tam sayıdan renk üretir.
    ///
    /// `Palette` içinden kullanılır; bu yüzden `internal` bırakıldı.
    /// Ekranlarda sabit renk kodu yazmak CLAUDE.md 6.1 ile yasaktır ve
    /// SwiftLint tarafından denetlenir.
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
