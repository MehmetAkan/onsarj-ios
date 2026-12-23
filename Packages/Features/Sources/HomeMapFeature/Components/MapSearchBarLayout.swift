import SwiftUI

/// Arama satırının yerleşimi: ilk alt görünüm (arama alanı) kalan genişliği doldurur, ikincisi (asistan dairesi) sağda
/// durur ve çapı arama alanının yüksekliğine eşittir.
///
/// Çap alanın yüksekliğinden, alanın genişliği de çaptan çıktığı için iki ölçü birbirine bağlıdır ve birden çok çözümü
/// vardır: alan bir an dar kalıp yer tutucu metni satır satır kırılırsa alan uzar, daire büyür, alan daha da daralır.
/// Ölçülen yüksekliği duruma yazmak bu büyük çözüme takılıp kalıyordu (klavye açıkken açılış akışından haritaya
/// geçişte daire 528 pt'ye çıkıp satırı ekranın dışına taşırıyordu). Yerleşim durum tutmaz; her geçişte en küçük çaptan
/// başlayıp en küçük çözümü bulur.
struct MapSearchBarLayout: Layout {
    /// Alan ile daire arasındaki boşluk.
    let spacing: CGFloat
    /// Dairenin en küçük çapı (dokunma alanı).
    let minDiameter: CGFloat

    /// Çap ile alan yüksekliğini eşitlemek için en çok kaç kez ölçüleceği. Tek satırlık metinde ikinci ölçümde,
    /// kırılan metinde birkaç ölçümde oturur; sınır, olağan dışı bir öneride döngünün uzamasını önler.
    private static let maxMeasurements = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let field = subviews.first else { return .zero }
        guard let width = proposal.width else {
            let ideal = field.sizeThatFits(.unspecified)
            let diameter = max(minDiameter, ideal.height)
            return CGSize(width: ideal.width + spacing + diameter, height: diameter)
        }
        let diameter = diameter(field: field, width: width)
        let fieldHeight = field.sizeThatFits(fieldProposal(width: width, diameter: diameter)).height
        return CGSize(width: width, height: max(diameter, fieldHeight))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let field = subviews.first else { return }
        let diameter = diameter(field: field, width: bounds.width)
        field.place(
            at: CGPoint(x: bounds.minX, y: bounds.midY),
            anchor: .leading,
            proposal: fieldProposal(width: bounds.width, diameter: diameter)
        )
        guard subviews.count > 1 else { return }
        subviews[1]
            .place(
                at: CGPoint(x: bounds.maxX, y: bounds.midY),
                anchor: .trailing,
                proposal: ProposedViewSize(width: diameter, height: diameter)
            )
    }

    /// Verilen genişlikte, alanın yüksekliğine eşit en küçük çap.
    private func diameter(field: LayoutSubview, width: CGFloat) -> CGFloat {
        var diameter = minDiameter
        for _ in 0..<Self.maxMeasurements {
            let height = field.sizeThatFits(fieldProposal(width: width, diameter: diameter)).height
            guard height > diameter else { break }
            diameter = height
        }
        return diameter
    }

    private func fieldProposal(width: CGFloat, diameter: CGFloat) -> ProposedViewSize {
        ProposedViewSize(width: max(0, width - spacing - diameter), height: nil)
    }
}
