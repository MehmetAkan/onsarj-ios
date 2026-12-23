import DesignSystem
import Localization
import NavigationEngine
import SwiftUI

/// Navigasyon haritasının düğmeleri: sağ kenarın ortasında "+" ve "−", sağ altta konuma dönüş.
///
/// Haritaya dokununca görünür, `MapControlsVisibility.hideDelay` boyunca dokunulmazsa kaybolur. Kamera takipte
/// değilse konuma dönüş düğmesi sürekli görünür (sürücü geri dönüşü bulabilsin); VoiceOver açıksa tüm düğmeler hep
/// görünür (dokununca gelen düğmeyi ekran okuyucu bulamaz). Her basış kaybolma süresini baştan başlatır.
struct NavigationMapControls: View {
    let camera: NavigationCameraControl
    let visibility: MapControlsVisibility
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if showsZoom {
                zoomButtons
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                    .transition(.opacity)
            }
            if showsRecenter {
                recenterButton
                    // Mapbox kaynak gösterimi (i) sağ altta, alt şeridin `Spacing.xl` üstünde (NavigationScreen
                    // `obscuredInsets`); görünür ve dokunulabilir kalır (CLAUDE.md 7).
                    .padding(.bottom, Spacing.xxl + Spacing.lg)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.sm)
        .animation(reduceMotion ? nil : .easeInOut, value: showsZoom)
        .animation(reduceMotion ? nil : .easeInOut, value: showsRecenter)
    }

    private var showsZoom: Bool {
        visibility.isRevealed || isVoiceOverOn
    }

    private var showsRecenter: Bool {
        showsZoom || !camera.isFollowing
    }

    /// Konuma dönüş: kamera izlerken simgenin ucu yukarı, izleme bozulunca sağ üste bakar.
    private var recenterButton: some View {
        button(
            .recenter,
            label: "navigation.map.recenter",
            id: "navigation.recenter",
            rotation: FloatingMapButton.recenterRotation(isFollowing: camera.isFollowing),
            action: camera.recenter
        )
    }

    private var zoomButtons: some View {
        VStack(spacing: Spacing.sm) {
            button(.zoomIn, label: "navigation.map.zoomIn", id: "navigation.zoomIn", action: camera.zoomIn)
            button(.zoomOut, label: "navigation.map.zoomOut", id: "navigation.zoomOut", action: camera.zoomOut)
        }
    }

    private func button(
        _ icon: AppIcon,
        label: LocalizedStringKey,
        id: String,
        rotation: Angle = .zero,
        action: @escaping () -> Void
    ) -> some View {
        FloatingMapButton(icon: icon, accessibilityLabel: label, bundle: .onsarj, iconRotation: rotation) {
            action()
            visibility.reveal()
        }
        .accessibilityIdentifier(id)
    }
}
