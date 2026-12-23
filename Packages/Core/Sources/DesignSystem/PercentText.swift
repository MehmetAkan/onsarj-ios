import SwiftUI

/// Büyük yüzde yazısı: yerel biçimde ("30%", Türkçede "%30"), yüzde işareti rakamlardan küçük. Ana sayfadaki araç
/// kartında ve navigasyondaki batarya kartında aynı görünür.
public enum PercentText {
    public static func emphasized(_ percent: Int, locale: Locale) -> AttributedString {
        var text = percent.formatted(.percent.locale(locale).attributed)
        let symbolRanges = text.runs.filter { $0.numberSymbol == .percent }.map(\.range)
        for range in symbolRanges {
            text[range].font = Typography.sectionTitle
        }
        return text
    }
}
