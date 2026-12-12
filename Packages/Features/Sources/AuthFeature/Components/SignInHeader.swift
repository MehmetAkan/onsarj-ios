import DesignSystem
import Localization
import SwiftUI

/// Kayıt/giriş adımlarının üst çubuğu. Modalda X (ve varsa geri), açılış akışında yalnızca geri; ikisi de yoksa
/// yalnızca başlık (geri dönülemeyen ad adımı).
struct SignInHeader: View {
    let titleKey: LocalizedStringKey
    let chrome: SignInStepChrome

    var body: some View {
        if let onClose = chrome.onClose {
            ModalHeader(
                Text(titleKey, bundle: .onsarj),
                backLabel: Text("common.back", bundle: .onsarj),
                onBack: chrome.onBack,
                closeLabel: Text("common.close", bundle: .onsarj),
                onClose: onClose
            )
            .background(Theme.backgroundPrimary)
        } else if let onBack = chrome.onBack {
            ScreenHeader(titleKey, backLabel: "common.back", bundle: .onsarj, onBack: onBack)
        } else {
            ScreenHeader(titleKey, bundle: .onsarj)
        }
    }
}

/// Bir adımın üst çubuğundaki eylemler; `nil` olan gösterilmez.
struct SignInStepChrome {
    var onBack: (() -> Void)?
    var onClose: (() -> Void)?
}
