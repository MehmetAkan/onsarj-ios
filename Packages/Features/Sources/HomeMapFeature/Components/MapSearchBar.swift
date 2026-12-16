import DesignSystem
import Localization
import SwiftUI

/// Alt sayfanın başlığındaki arama satırı: arama alanı ve yapay zekâ asistanı butonu.
///
/// İki ayrı öğedir. Arama alanı kalan genişliği doldurur; arama alanı gibi görünür ama bir
/// düğmedir: metin almaz, klavye açmaz, alt sayfayı büyütmez. Dokunulduğunda `onSearch` çağrılır
/// ve arama ayrı bir ekranda açılır (K-25). VoiceOver'da yer tutucu metniyle düğme olarak okunur. Asistan butonu
/// daire biçimindedir ve yüksekliği arama alanınınkine eşittir; yazı büyüdükçe birlikte büyür (`MapSearchBarLayout`).
struct MapSearchBar: View {
    let onSearch: () -> Void
    let onAssistant: () -> Void

    var body: some View {
        MapSearchBarLayout(spacing: Spacing.sm, minDiameter: Spacing.minTapTarget) {
            searchField
            assistantButton
        }
        .font(Typography.body)
    }

    private var searchField: some View {
        Button(action: onSearch) {
            HStack(spacing: Spacing.sm) {
                AppIcon.search
                    .foregroundStyle(Theme.textSecondary)
                Text("home.search.placeholder", bundle: .onsarj)
                    .foregroundStyle(Theme.textPlaceholder)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, Spacing.md)
            .padding(.horizontal, Spacing.lg)
            .frame(minHeight: Spacing.minTapTarget)
            .background(Theme.backgroundCard, in: fieldShape)
            .contentShape(fieldShape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("home.search.placeholder", bundle: .onsarj))
    }

    private var assistantButton: some View {
        Button(action: onAssistant) {
            AppIcon.assistant
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.backgroundCard, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("home.accessibility.assistant", bundle: .onsarj))
    }

    private var fieldShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.field)
    }
}
