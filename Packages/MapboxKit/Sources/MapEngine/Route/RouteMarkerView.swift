import DesignSystem
import SwiftUI

/// Rota noktasının haritadaki işareti: başlangıçta küçük nokta, ara durakta iğne, hedefte bayrak.
///
/// İstasyon pini gibi bir kez çizilip stile görsel olarak eklenir (`RouteLayer`). İşaretin merkezi noktanın
/// konumudur.
struct RouteMarkerView: View {
    /// Kaynak ölçüler (pt).
    enum Metrics {
        /// Başlangıç noktasının çapı (beyaz çerçeve hariç) ve çerçevesi.
        static let originDiameter: CGFloat = 12
        static let originBorderWidth: CGFloat = 3
        /// İğne ve bayrak dairesinin çapı.
        static let badgeDiameter: CGFloat = 32
        /// Dairenin ince çerçevesi; beyaz daireyi açık haritadan ayırır.
        static let badgeBorderWidth: CGFloat = 1
        /// Görselin kutusu: gölgeye yer açmak için dairenin çevresinde boşluk.
        static let boxPadding: CGFloat = Spacing.xs
        /// Gölgenin yarıçapı ve aşağı kayması.
        static let shadowRadius: CGFloat = Spacing.xs
        static let shadowOffsetY: CGFloat = Spacing.xs / 2
    }

    let kind: MapRoutePreview.Marker.Kind

    var body: some View {
        content
            .shadow(color: Theme.shadowFloating, radius: Metrics.shadowRadius, y: Metrics.shadowOffsetY)
            .padding(Metrics.boxPadding)
    }

    @ViewBuilder private var content: some View {
        switch kind {
        case .origin:
            Circle()
                .fill(Theme.routeEstimateCasing)
                .frame(width: Metrics.originDiameter, height: Metrics.originDiameter)
                .padding(Metrics.originBorderWidth)
                .background(Theme.mapPinSurface, in: Circle())
        case .stop:
            badge(.routeStop)
        case .destination:
            badge(.routeDestination)
        }
    }

    private func badge(_ icon: AppIcon) -> some View {
        icon
            .font(Typography.secondary)
            .foregroundStyle(Theme.textPrimary)
            .frame(width: Metrics.badgeDiameter, height: Metrics.badgeDiameter)
            .background(Theme.mapPinSurface, in: Circle())
            .overlay { Circle().strokeBorder(Theme.mapPinBorder, lineWidth: Metrics.badgeBorderWidth) }
    }
}

#if DEBUG
#Preview("Rota noktası işaretleri") {
    HStack(spacing: Spacing.lg) {
        ForEach(MapRoutePreview.Marker.Kind.allCases, id: \.self) { RouteMarkerView(kind: $0) }
    }
    .padding(Spacing.xl)
    .background(Theme.backgroundSheet)
}
#endif
