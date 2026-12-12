import CoreGraphics
import Testing

@testable import MapEngine

@Suite("Mapbox öğelerinin ekran butonlarına göre yerleşimi")
struct MapControlsLayoutTests {
    private let layout = MapControlsLayout(top: 8, horizontalMargin: 20, rowHeight: 44, spacing: 8)

    @Test("Bilgi butonu sol kenarda, alt kenarı verilen yükseklikte; uzaklık güvenli alan kılavuzundan ölçülür")
    func attributionFollowsTheGivenBottom() {
        var layout = layout
        layout.attributionBottomY = 472
        let margins = layout.ornamentMargins(safeAreaBottomY: 840)
        #expect(margins.attributionButton == CGPoint(x: 20, y: 368))
    }

    @Test("Bilgi butonu güvenli alanın altına inmez; yükseklik verilmezse Mapbox'ın yerinde kalır")
    func attributionDefaults() {
        var layout = layout
        layout.attributionBottomY = 860
        #expect(layout.ornamentMargins(safeAreaBottomY: 840).attributionButton == CGPoint(x: 20, y: 0))
        layout.attributionBottomY = nil
        #expect(layout.ornamentMargins(safeAreaBottomY: 840).attributionButton == nil)
    }

    @Test("Ölçek çubuğu sol üstte, pusula sağ üstteki butonun altında")
    func scaleBarAndCompassSitAtTheTop() {
        let margins = layout.ornamentMargins(safeAreaBottomY: 840)
        #expect(margins.scaleBar == CGPoint(x: 20, y: 8))
        #expect(margins.compass == CGPoint(x: 20, y: 60))
    }
}
