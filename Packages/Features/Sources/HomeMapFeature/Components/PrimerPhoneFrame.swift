import DesignSystem
import SwiftUI

/// İzin açıklama ekranının telefon çizimi: verilen alana sığan bir telefon çerçevesi, içinde ekranın çizimi.
///
/// Telefonun üst kısmı görünür; alt kısmı alanın dışına taşar ve sayfa zeminine solarak kaybolur. Ekranın içeriği
/// `PrimerPhoneMetrics.referenceWidth` genişliğinde çizilir ve telefonun gerçek boyutuna ölçeklenir; böylece çizim
/// her ekran boyutunda aynı oranda durur ve yazı boyutu ayarından etkilenmez (çizim ekran okuyucudan gizlidir).
struct PrimerPhoneFrame<Screen: View>: View {
    private let screen: Screen

    init(@ViewBuilder screen: () -> Screen) {
        self.screen = screen()
    }

    var body: some View {
        GeometryReader { proxy in
            let width = phoneWidth(in: proxy.size)
            phone(width: width)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
                .clipped()
                .overlay(alignment: .bottom) { fade(height: proxy.size.height) }
        }
        .accessibilityHidden(true)
    }

    private func phoneWidth(in size: CGSize) -> CGFloat {
        let bezel = 1 + PrimerPhoneMetrics.bezelShare * 2
        let byHeight = size.height / (PrimerPhoneMetrics.screenAspect * PrimerPhoneMetrics.visibleShare) / bezel
        return max(0, min(size.width * PrimerPhoneMetrics.maxWidthShare / bezel, byHeight))
    }

    private func phone(width: CGFloat) -> some View {
        let bezel = width * PrimerPhoneMetrics.bezelShare
        let corner = width * PrimerPhoneMetrics.cornerShare
        let scale = width / PrimerPhoneMetrics.referenceWidth
        return
            screen
            .frame(
                width: PrimerPhoneMetrics.referenceWidth,
                height: PrimerPhoneMetrics.referenceWidth * PrimerPhoneMetrics.screenAspect,
                alignment: .top
            )
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: width, height: width * PrimerPhoneMetrics.screenAspect, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(alignment: .top) { island(width: width) }
            .padding(bezel)
            .background(
                Theme.illustrationDevice,
                in: RoundedRectangle(cornerRadius: corner + bezel, style: .continuous)
            )
    }

    private func island(width: CGFloat) -> some View {
        Capsule()
            .fill(Theme.illustrationDevice)
            .frame(
                width: width * PrimerPhoneMetrics.islandWidthShare, height: width * PrimerPhoneMetrics.islandHeightShare
            )
            .padding(.top, width * PrimerPhoneMetrics.islandTopShare)
    }

    private func fade(height: CGFloat) -> some View {
        LinearGradient(
            colors: [Theme.backgroundPrimary.opacity(0), Theme.backgroundPrimary],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(height: height * PrimerPhoneMetrics.fadeShare)
    }
}

/// Çizimin oranları; telefonun genişliğine göredir.
enum PrimerPhoneMetrics {
    /// Ekran çiziminin tasarlandığı genişlik (pt); içerik bu genişlikte yerleşip ölçeklenir.
    static let referenceWidth: CGFloat = 300
    /// Ekranın yüksekliğinin genişliğine oranı.
    static let screenAspect: CGFloat = 2.1
    /// Telefonun alana göre en fazla genişliği.
    static let maxWidthShare: CGFloat = 0.68
    /// Telefon yüksekliğinin alanda görünen payı; kalanı alttan taşar.
    static let visibleShare: CGFloat = 0.62
    /// Çerçevenin kalınlığı.
    static let bezelShare: CGFloat = 0.035
    /// Ekran köşesinin yarıçapı.
    static let cornerShare: CGFloat = 0.15
    /// Ön kamera adasının genişliği, yüksekliği ve ekranın üstünden uzaklığı.
    static let islandWidthShare: CGFloat = 0.3
    static let islandHeightShare: CGFloat = 0.085
    static let islandTopShare: CGFloat = 0.035
    /// Alanın altında zemine solan kısmın payı.
    static let fadeShare: CGFloat = 0.35
}
