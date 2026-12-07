import CoreGraphics
import Testing

@testable import MapEngine

@Suite("Mapbox öğelerinin üst sıraya göre yerleşimi")
struct MapControlsLayoutTests {
    private let layout = MapControlsLayout(top: 8, horizontalMargin: 16, rowHeight: 44, spacing: 8)
    private let logoSize = CGSize(width: 85, height: 21)

    @Test("Logo sol üstte, sıranın dikey ortasında; bilgi butonu hemen sağında, sırayla aynı hizada")
    func attributionSharesTheTopRow() {
        let margins = layout.ornamentMargins(logoSize: logoSize)
        #expect(margins.logo == CGPoint(x: 16, y: 19.5))
        #expect(margins.attributionButton == CGPoint(x: 101, y: 8))
    }

    @Test("Ölçek çubuğu atfın, pusula sağ üstteki butonun altında")
    func scaleBarAndCompassSitBelowTheRow() {
        let margins = layout.ornamentMargins(logoSize: logoSize)
        #expect(margins.scaleBar == CGPoint(x: 16, y: 60))
        #expect(margins.compass == CGPoint(x: 16, y: 60))
    }
}
