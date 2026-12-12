import DesignSystem
import OnsarjDomain
import SwiftUI

/// "Durağı düzenle" işareti. Düzenlenen durak: beyaz daire içinde yeşil halka ve şimşek. Alternatif: beyaz daire
/// içinde kart numarası. İkisinde de istasyon pini gibi sağ altta beyaz çerçeveli müsaitlik noktası vardır
/// (`StationPinView` renkleri). Seçili işaret büyür ve çerçevesi pin seçimi gibi yeşil kalınlaşır.
///
/// Bir kez çizilip stile görsel olarak eklenir (`StopEditLayer`, CLAUDE.md 5.4); işaretin merkezi istasyonun
/// konumudur.
struct StopEditMarkerView: View {
    enum Kind: Hashable {
        case current
        case alternative(number: Int)
    }

    /// Kaynak ölçüler (pt).
    enum Metrics {
        /// Dairenin çapı (çerçeve dahil).
        static let diameter: CGFloat = 30
        static let borderWidth: CGFloat = 1.5
        static let selectedBorderWidth: CGFloat = 3
        /// Düzenlenen durağın iç halkası: daireden bu kadar içeride, bu kalınlıkta.
        static let ringInset: CGFloat = 4
        static let ringWidth: CGFloat = 2.5
        /// Müsaitlik noktası (beyaz çerçeve hariç) ve çerçevesi.
        static let dotDiameter: CGFloat = 9
        static let dotBorderWidth: CGFloat = 2
        /// Seçili işaretin büyüme katı (istasyon pini gibi).
        static let selectedScale: CGFloat = 1.35
        /// Görselin kutusu: büyümeye ve gölgeye yer açmak için dairenin çevresinde boşluk.
        static let boxPadding: CGFloat = Spacing.md
        static let shadowRadius: CGFloat = Spacing.xs
        static let shadowOffsetY: CGFloat = Spacing.xs / 2
    }

    let kind: Kind
    let availability: StationAvailability
    let isSelected: Bool

    var body: some View {
        badge
            .overlay(alignment: .bottomTrailing) { dot }
            .scaleEffect(isSelected ? Metrics.selectedScale : 1)
            .shadow(color: Theme.shadowFloating, radius: Metrics.shadowRadius, y: Metrics.shadowOffsetY)
            .padding(Metrics.boxPadding)
    }

    private var badge: some View {
        content
            .frame(width: Metrics.diameter, height: Metrics.diameter)
            .background(Theme.mapPinSurface, in: Circle())
            .overlay {
                Circle()
                    .strokeBorder(
                        isSelected ? Theme.mapPinSelected : Theme.mapPinBorder,
                        lineWidth: isSelected ? Metrics.selectedBorderWidth : Metrics.borderWidth)
            }
    }

    @ViewBuilder private var content: some View {
        switch kind {
        case .current:
            AppIcon.charger
                .font(Typography.captionSmall.weight(.bold))
                .foregroundStyle(Theme.mapPinSelected)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay {
                    Circle()
                        .strokeBorder(Theme.mapPinSelected, lineWidth: Metrics.ringWidth)
                        .padding(Metrics.ringInset)
                }
        case .alternative(let number):
            Text(verbatim: "\(number)")
                .font(Typography.captionSmall.weight(.bold).monospacedDigit())
                .foregroundStyle(Theme.textPrimary)
        }
    }

    private var dot: some View {
        Circle()
            .fill(StationPinView.color(for: availability))
            .frame(width: Metrics.dotDiameter, height: Metrics.dotDiameter)
            .padding(Metrics.dotBorderWidth)
            .background(Theme.mapPinSurface, in: Circle())
    }
}

#if DEBUG
#Preview("Durağı düzenle işaretleri") {
    HStack(spacing: 0) {
        StopEditMarkerView(kind: .current, availability: .available, isSelected: true)
        StopEditMarkerView(kind: .current, availability: .partial, isSelected: false)
        StopEditMarkerView(kind: .alternative(number: 1), availability: .available, isSelected: false)
        StopEditMarkerView(kind: .alternative(number: 2), availability: .unknown, isSelected: true)
        StopEditMarkerView(kind: .alternative(number: 12), availability: .unavailable, isSelected: false)
    }
    .padding(Spacing.xl)
    .background(Theme.backgroundSheet)
}
#endif
