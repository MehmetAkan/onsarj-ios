import Testing
import UIKit

@testable import NavigationEngine

/// Navigasyon haritasının kamera dolgusu: telefonda (yükseklik 0) kapalı alan olduğu gibi geçer; araç ekranında ok
/// görünür alanın alt üçte birine çıkar.
@MainActor
struct NavigationMapPaddingTests {
    @Test func withoutLiftPaddingIsUnchanged() {
        let padding = UIEdgeInsets(top: 120, left: 0, bottom: 260, right: 0)
        let camera = NavigationMapContainer.cameraPadding(insideSafeArea: padding, lift: 0, visibleHeight: 400)
        #expect(camera == padding)
    }

    @Test func liftRaisesOnlyTheBottomByTheVisibleFraction() {
        let padding = UIEdgeInsets(top: 10, left: 300, bottom: 0, right: 20)
        let camera = NavigationMapContainer.cameraPadding(insideSafeArea: padding, lift: 0.25, visibleHeight: 400)
        #expect(camera == UIEdgeInsets(top: 10, left: 300, bottom: 100, right: 20))
    }

    @Test func liftIsClampedAndIgnoresNegativeHeight() {
        let padding = UIEdgeInsets.zero
        #expect(
            NavigationMapContainer.cameraPadding(insideSafeArea: padding, lift: 2, visibleHeight: 100).bottom == 100)
        #expect(
            NavigationMapContainer.cameraPadding(insideSafeArea: padding, lift: 0.25, visibleHeight: -50).bottom == 0)
    }
}
