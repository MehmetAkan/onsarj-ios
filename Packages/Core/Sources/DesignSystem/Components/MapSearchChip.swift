import SwiftUI

/// Haritada gösterilen yer türü aramasının etiketi: türün simgesi ve adı, aramanın durumu ve aramayı kaldıran "×".
/// Ana sayfa ve navigasyon haritası aynı etiketi kullanır; durum metinlerini çağıran verir.
///
/// Durum etiketin içinde yazar, böylece harita boş kalsa da kullanıcı nedenini görür: aranırken bekleme göstergesi,
/// sonuç yoksa ya da yalnızca uzakta varsa kısa bir not, arama yapılamadıysa mesaj ve "Tekrar dene". Satır sığmazsa
/// (büyük yazı) durum alt satıra geçer.
///
/// ```swift
/// MapSearchChip(
///     icon: category.icon, title: Text(category.titleKey, bundle: .onsarj), status: .loading(Text("…")),
///     clearLabel: Text("mapSearch.clear", bundle: .onsarj), onClear: clear)
/// ```
public struct MapSearchChip: View {
    /// Aramanın etikette görünen durumu.
    public enum Status {
        /// Sonuçlar haritada; not yok.
        case none
        /// Aranıyor; bekleme göstergesinin VoiceOver etiketiyle.
        case loading(Text)
        /// Kısa not ("Bu bölgede bulunamadı").
        case note(Text)
        /// Arama yapılamadı: mesaj ve "Tekrar dene".
        case failed(Text, retryLabel: Text, onRetry: () -> Void)
    }

    /// Etiketin ve öğelerinin UI test kimlikleri.
    public enum Identifier {
        public static let chip = "mapSearch"
        public static let status = "mapSearch.status"
        public static let retry = "mapSearch.retry"
        public static let clear = "mapSearch.clear"
    }

    private let icon: AppIcon
    private let title: Text
    private let status: Status
    private let clearLabel: Text
    private let onClear: () -> Void

    /// - Parameters:
    ///   - icon: Yer türünün simgesi (haritadaki pinlerle aynı).
    ///   - title: Yer türünün adı ("Camiler").
    ///   - status: Aramanın durumu.
    ///   - clearLabel: "×" düğmesinin VoiceOver etiketi.
    ///   - onClear: "×": arama ve pinler kalkar.
    public init(icon: AppIcon, title: Text, status: Status, clearLabel: Text, onClear: @escaping () -> Void) {
        self.icon = icon
        self.title = title
        self.status = status
        self.clearLabel = clearLabel
        self.onClear = onClear
    }

    public var body: some View {
        HStack(spacing: Spacing.sm) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.sm) { content }
                VStack(alignment: .leading, spacing: Spacing.xs) { content }
            }
            .accessibilityElement(children: .combine)
            if case .failed(_, let retryLabel, let onRetry) = status {
                Button(action: onRetry) {
                    retryLabel
                        .font(Typography.buttonSmall)
                        .foregroundStyle(Theme.textPrimary)
                        .frame(minHeight: Spacing.minTapTarget)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier(Identifier.retry)
            }
            CircleIconButton(icon: .close, accessibilityLabel: clearLabel, size: .compact, action: onClear)
                .accessibilityIdentifier(Identifier.clear)
        }
        .padding(.leading, Spacing.md)
        .padding(.trailing, Spacing.xs)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.card))
        .shadow(color: Theme.shadowFloating, radius: Spacing.xs)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Identifier.chip)
    }

    @ViewBuilder private var content: some View {
        Label {
            title
                .font(Typography.bodyStrong)
                .foregroundStyle(Theme.textPrimary)
        } icon: {
            icon
                .font(Typography.bodyStrong)
                .foregroundStyle(Theme.mapSearchResultFill)
        }
        .lineLimit(1)
        statusView
    }

    @ViewBuilder private var statusView: some View {
        switch status {
        case .none:
            EmptyView()
        case .loading(let label):
            ProgressView()
                .accessibilityLabel(label)
        case .note(let text), .failed(let text, _, _):
            text
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(Identifier.status)
        }
    }
}

#if DEBUG
#Preview("Haritadaki arama etiketi") {
    VStack(alignment: .leading, spacing: Spacing.md) {
        MapSearchChip(
            icon: .categoryPharmacy, title: Text(verbatim: "Eczaneler"), status: .loading(Text(verbatim: "Aranıyor")),
            clearLabel: Text(verbatim: "Aramayı kaldır"), onClear: {})
        MapSearchChip(
            icon: .categoryMosque, title: Text(verbatim: "Camiler"), status: .none,
            clearLabel: Text(verbatim: "Aramayı kaldır"), onClear: {})
        MapSearchChip(
            icon: .categoryATM, title: Text(verbatim: "ATM'ler"), status: .note(Text(verbatim: "Bulunamadı")),
            clearLabel: Text(verbatim: "Aramayı kaldır"), onClear: {})
        MapSearchChip(
            icon: .categoryRestaurant, title: Text(verbatim: "Restoranlar"),
            status: .failed(Text(verbatim: "Bağlantı yok"), retryLabel: Text(verbatim: "Tekrar dene"), onRetry: {}),
            clearLabel: Text(verbatim: "Aramayı kaldır"), onClear: {})
    }
    .padding(Spacing.screenMargin)
    .background(Theme.backgroundSubtle)
}
#endif
