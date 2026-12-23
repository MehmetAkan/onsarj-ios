import DesignSystem
import OnsarjDomain
import SwiftUI

/// Haritadaki seçili olmayan istasyon pini: küçük daire içinde ağ logosu, sağ altında müsaitlik noktası; sap yoktur.
/// Seçilen istasyon büyük pinle (`StationPinView`) çizilir.
///
/// Proje sahibinin kararı (2026-12-23): büyük pinler uzaklaşınca birbirini kapatıyor ve erken kümeleniyordu; ABRP'deki
/// gibi küçük, ondan biraz büyük pin. Logosu olmayan istasyon renkli daire içinde dolu şimşektir; haritanın kendi yer
/// simgelerinden ayrılır. Görsel bir kez çizilir; yakınlaşmaya göre boyu `StationLayer` ayarlar (`iconSize`). Konum
/// noktası dairenin merkezidir.
struct StationCompactPinView: View {
    /// Görselin ölçüleri (pt); en yakın görünümdeki boy. Uzakta `StationLayer.compactPinSize` ile küçülür.
    enum Metrics {
        /// Daire (çerçeve dahil).
        static let circleDiameter: CGFloat = 30
        /// Dairenin çerçevesi.
        static let borderWidth: CGFloat = 1.5
        /// Logo alanı; logo bu daireye kırpılır.
        static let logoDiameter: CGFloat = 22
        /// Müsaitlik noktası (beyaz çerçeve hariç) ve çerçevesi.
        static let dotDiameter: CGFloat = 9
        static let dotBorderWidth: CGFloat = 1.5
        /// Gölge ve noktanın taşması için kutunun kenar payı; daire kutunun ortasında kalır.
        static let margin: CGFloat = Spacing.xs
        static let shadowRadius: CGFloat = 2
        static let shadowOffsetY: CGFloat = 1

        /// Görselin kutusu (kare).
        static var boxSide: CGFloat { circleDiameter + margin * 2 }
    }

    let availability: StationAvailability
    /// Ağ logosu; yoksa `mapPinGenericFill` daire içinde dolu şimşek çizilir.
    let logo: Image?

    var body: some View {
        circle
            .overlay(alignment: .bottomTrailing) { dot }
            .frame(width: Metrics.boxSide, height: Metrics.boxSide)
    }

    private var circle: some View {
        Circle()
            .fill(logo == nil ? Theme.mapPinGenericFill : Theme.mapPinSurface)
            .overlay {
                Circle()
                    .strokeBorder(logo == nil ? Theme.onMapCluster : Theme.mapPinBorder, lineWidth: Metrics.borderWidth)
            }
            .overlay { content }
            .frame(width: Metrics.circleDiameter, height: Metrics.circleDiameter)
            .shadow(color: Theme.shadowFloating, radius: Metrics.shadowRadius, y: Metrics.shadowOffsetY)
    }

    @ViewBuilder private var content: some View {
        if let logo {
            logo
                .resizable()
                .scaledToFit()
                .frame(width: Metrics.logoDiameter, height: Metrics.logoDiameter)
                .clipShape(Circle())
        } else {
            AppIcon.mapPinCharger
                .font(Typography.secondary.weight(.bold))
                .foregroundStyle(Theme.mapPinGenericIcon)
        }
    }

    /// Dairenin sağ alt köşesine oturan müsaitlik noktası; beyaz çerçeve onu daireden ayırır.
    private var dot: some View {
        Circle()
            .fill(StationPinView.color(for: availability))
            .padding(Metrics.dotBorderWidth)
            .background(Circle().fill(Theme.mapPinSurface))
            .frame(
                width: Metrics.dotDiameter + Metrics.dotBorderWidth * 2,
                height: Metrics.dotDiameter + Metrics.dotBorderWidth * 2)
    }
}

#if DEBUG
#Preview("Küçük istasyon pini") {
    HStack(spacing: Spacing.lg) {
        ForEach(StationAvailability.allCases, id: \.self) { availability in
            StationCompactPinView(availability: availability, logo: nil)
        }
    }
    .padding(Spacing.xl)
    .background(Theme.backgroundSheet)
}
#endif
