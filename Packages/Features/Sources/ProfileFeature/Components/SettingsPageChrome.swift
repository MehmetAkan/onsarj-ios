import DesignSystem
import Localization
import SwiftUI

extension View {
    /// Ayarlar sayfalarının ortak iskeleti: `ModalHeader` (ortada başlık, solda isteğe bağlı geri, sağda X), sayfa
    /// zemini ve gizli sistem çubuğu. Plan seçenekleri ve araç ayarlarıyla aynı dil.
    /// - Parameters:
    ///   - title: Sayfanın başlığı.
    ///   - onBack: `nil` ise sayfa yığının köküdür, geri oku yoktur.
    ///   - onClose: X; Ayarlar modalının tamamını kapatır.
    func settingsPage(_ title: Text, onBack: (() -> Void)?, onClose: @escaping () -> Void) -> some View {
        safeAreaInset(edge: .top, spacing: 0) {
            ModalHeader(
                title,
                backLabel: Text("common.back", bundle: .onsarj),
                onBack: onBack,
                closeLabel: Text("common.close", bundle: .onsarj),
                onClose: onClose
            )
            .background(Theme.backgroundSheet)
        }
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .hidesNavigationBar()
    }

    /// Ayarlar sayfasının kaydırılan içeriği: ekran kenar boşluğu ve gruplar arası boşluk.
    func settingsContent() -> some View {
        padding(.horizontal, Spacing.screenMargin)
            .padding(.vertical, Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Ayarlar sayfasında başlıklı bölüm: kartın üstünde, satır metniyle aynı hizada küçük gri başlık ve altında içerik
/// (ör. kart).
struct SettingsSection<Content: View>: View {
    let titleKey: LocalizedStringKey
    @ViewBuilder let content: () -> Content

    init(_ titleKey: LocalizedStringKey, @ViewBuilder content: @escaping () -> Content) {
        self.titleKey = titleKey
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(titleKey, bundle: .onsarj)
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, Spacing.lg)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }
}
