import SwiftUI
import Testing

@testable import DesignSystem

/// "Konumuma dön" simgesinin yönü: izlerken yukarı, izleme bozulunca sağ üst.
@MainActor
struct RecenterRotationTests {
    @Test func pointsUpWhileFollowing() {
        #expect(FloatingMapButton.recenterRotation(isFollowing: true) == .zero)
    }

    @Test func pointsToTopRightWhenNotFollowing() {
        #expect(FloatingMapButton.recenterRotation(isFollowing: false) == .degrees(45))
    }
}
