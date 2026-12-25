import DesignSystem
import NavigationEngine
import SwiftUI

/// Navigasyonun üst satırı: solda yön kartı, sağda üst üste binen hız daireleri; ikisi üst kenardan hizalanır.
///
/// Yön kartının azami genişliği vardır ve göstergeye doğru büyümez, aradaki boşluk esner. Gösterge hiç kesilmez.
struct NavigationTopBar: View {
    let maneuver: NavigationManeuver
    let speed: NavigationSpeed

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            ManeuverBanner(maneuver: maneuver)
            Spacer(minLength: 0)
            SpeedIndicator(speed: speed)
                .fixedSize()
        }
    }
}

#if DEBUG
#Preview("Yön kartı ve hız") {
    VStack(spacing: Spacing.xl) {
        NavigationTopBar(
            maneuver: NavigationManeuver(
                kind: .left, text: "3150. Sokak'a sola dönün", roadName: "3150. Sok.", distanceMeters: 20),
            speed: NavigationSpeed(current: 40, limit: 50))
        NavigationTopBar(
            maneuver: NavigationManeuver(
                kind: .right, text: "", roadName: "Mustafa Kemal Atatürk Bul.", distanceMeters: 1_200),
            speed: NavigationSpeed(current: 72, limit: 50))
        NavigationTopBar(
            maneuver: NavigationManeuver(kind: .slightRight, text: "", distanceMeters: 400),
            speed: NavigationSpeed(current: 0, limit: nil))
        NavigationTopBar(
            maneuver: NavigationManeuver(kind: .straight, text: "", roadName: "O-4", distanceMeters: 3_000),
            speed: NavigationSpeed(current: 124, limit: 120))
    }
    .padding(Spacing.screenMargin)
    .frame(maxHeight: .infinity, alignment: .top)
    .background(Theme.backgroundSubtle)
}
#endif
