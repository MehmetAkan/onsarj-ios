import SwiftUI
import UIKit

extension OpenURLAction {
    /// iOS Ayarlar'daki uygulama sayfasını açar (dil, konum izni).
    func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        callAsFunction(url)
    }
}
