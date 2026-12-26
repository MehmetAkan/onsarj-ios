import Localization
import LocationKit
import SwiftUI
import UIKit

/// Konum izni reddedilmişken navigasyon başlatılmak istendi ("Sürüş" ya da yarım kalan yolculukta "Devam et"):
/// navigasyon cihazın konumu olmadan ilerleyemez; "Ayarlar'ı Aç / Vazgeç" uyarısı gösterilir, navigasyon başlamaz
/// (CLAUDE.md bölüm 7).
private struct DriveLocationDeniedAlert: ViewModifier {
    @Binding var isPresented: Bool
    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        content
            .alert(Text("navigation.locationDenied.title", bundle: .onsarj), isPresented: $isPresented) {
                Button(action: openSettings) {
                    Text("navigation.locationDenied.openSettings", bundle: .onsarj)
                }
                Button(role: .cancel) {
                } label: {
                    Text("common.cancel", bundle: .onsarj)
                }
            } message: {
                Text("navigation.locationDenied.message", bundle: .onsarj)
            }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

extension View {
    /// Konum izni reddedilmişken navigasyonun başlatılamadığını söyleyen uyarı.
    func driveLocationDeniedAlert(isPresented: Binding<Bool>) -> some View {
        modifier(DriveLocationDeniedAlert(isPresented: isPresented))
    }
}

extension AppDependencies {
    /// Navigasyon şu an başlatılamaz mı: cihazın konumuyla ilerler ve konum izni reddedilmiş. İzin hiç sorulmadıysa
    /// navigasyon başlar; Mapbox Navigation SDK sistem penceresini kendisi açar.
    var isDrivingBlockedByLocation: Bool {
        navigationUsesDeviceLocation && locationSource.authorization == .denied
    }

    /// Araçtan navigasyon şu an başlatılamaz mı: cihazın konumuyla ilerler ve konum izni verilmemiş. Telefondan farklı
    /// olarak hiç sorulmamış izin de engeller; sistem penceresi araç ekranında açılamaz, izin telefondan verilir.
    var isCarDrivingBlockedByLocation: Bool {
        navigationUsesDeviceLocation && locationSource.authorization != .authorized
    }
}
