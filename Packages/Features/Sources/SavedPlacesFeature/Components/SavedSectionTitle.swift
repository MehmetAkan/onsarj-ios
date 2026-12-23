import DesignSystem
import Localization
import SwiftUI

/// Bölüm başlığı: "Kayıtlı yerler", "Kayıtlı planlar". Bölümün bir eylemi varsa (ör. "Yer ekle") başlığın sağında
/// yuvarlak simge düğmesi olarak durur; kaydırılan içerikten bağımsız olarak her zaman görünür.
struct SavedSectionTitle: View {
    /// Başlığın sağındaki eylem.
    struct Action {
        let icon: AppIcon
        let accessibilityLabel: Text
        /// UI testlerinin düğmeyi bulduğu kimlik.
        let identifier: String
        let perform: () -> Void
    }

    private let key: LocalizedStringKey
    private let action: Action?

    init(_ key: LocalizedStringKey, action: Action? = nil) {
        self.key = key
        self.action = action
    }

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Text(key, bundle: .onsarj)
                .font(Typography.sectionTitle)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let action {
                CircleIconButton(
                    icon: action.icon, accessibilityLabel: action.accessibilityLabel, size: .compact,
                    action: action.perform
                )
                .accessibilityIdentifier(action.identifier)
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
    }
}
