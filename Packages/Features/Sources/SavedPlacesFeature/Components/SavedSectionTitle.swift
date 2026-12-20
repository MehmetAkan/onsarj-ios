import DesignSystem
import Localization
import SwiftUI

/// Bölüm başlığı: "Kayıtlı yerler", "Kayıtlı planlar".
struct SavedSectionTitle: View {
    private let key: LocalizedStringKey

    init(_ key: LocalizedStringKey) {
        self.key = key
    }

    var body: some View {
        Text(key, bundle: .onsarj)
            .font(Typography.sectionTitle)
            .foregroundStyle(Theme.textPrimary)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, Spacing.screenMargin)
    }
}
