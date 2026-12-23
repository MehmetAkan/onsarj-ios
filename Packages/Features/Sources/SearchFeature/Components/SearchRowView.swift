import DesignSystem
import Localization
import SwiftUI

/// Arama sayfasındaki bir satır: solda türünün simgesi, yanında başlık; konumu alınırken sağda ilerleme göstergesi.
///
/// Şarj istasyonunun simgesi dolu bir dairenin içindedir; diğer türlerin simgesi aynı genişlikte
/// bir sütunda durur, böylece başlıklar hizalı kalır. VoiceOver başlığı ve satır türünü okur.
struct SearchRowView: View {
    let row: SearchRow
    var isResolving = false

    var body: some View {
        SearchRowLayout(title: Text(row.title), accessibilityValue: kindDescription, isBusy: isResolving) {
            icon
        }
    }

    @ViewBuilder private var icon: some View {
        switch row.kind {
        case .place:
            AppIcon.place
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
        case .history:
            AppIcon.history
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var kindDescription: Text {
        switch row.kind {
        case .place: Text("search.accessibility.kind.place", bundle: .onsarj)
        case .history: Text("search.accessibility.kind.history", bundle: .onsarj)
        }
    }
}

/// Seçim kipinin ilk satırı: "Benim konumum".
struct CurrentLocationRowView: View {
    var body: some View {
        SearchRowLayout(
            title: Text("routePlanning.currentLocation", bundle: .onsarj), accessibilityValue: nil, isBusy: false
        ) {
            AppIcon.currentLocation
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

/// Kayıt kipinin ilk satırı: "Haritada seç".
struct ChooseOnMapRowView: View {
    var body: some View {
        SearchRowLayout(title: Text("mapPicker.choose", bundle: .onsarj), accessibilityValue: nil, isBusy: false) {
            AppIcon.chooseOnMap
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

/// Arama satırlarının ortak yerleşimi: yazı boyutuyla büyüyen simge sütunu ve başlık.
private struct SearchRowLayout<Icon: View>: View {
    let title: Text
    let accessibilityValue: Text?
    /// Satırın konumu alınıyor: sağda ilerleme göstergesi.
    let isBusy: Bool
    @ViewBuilder let icon: Icon

    /// Simge sütununun genişliği; yazı boyutuyla büyür.
    @ScaledMetric(relativeTo: .body) private var iconColumn = Spacing.xxl

    var body: some View {
        HStack(spacing: Spacing.md) {
            icon
                .frame(width: iconColumn, height: iconColumn)
            title
                .font(Typography.body)
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            if isBusy {
                ProgressView()
            }
        }
        .padding(.vertical, Spacing.sm)
        .frame(minHeight: Spacing.minTapTarget)
        .contentShape(Rectangle())
        // Ayırıcı satır içeriğinin sağ kenarında biter; iOS 18 varsayılan olarak ekran kenarına uzatır.
        .alignmentGuide(.listRowSeparatorTrailing) { dimensions in dimensions[.trailing] }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(accessibilityValue ?? Text(verbatim: ""))
        .accessibilityAddTraits(.isButton)
    }
}
