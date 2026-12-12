import DesignSystem
import Localization
import SwiftUI

/// Açık kaynak lisansları: uygulamanın kullandığı paketler; satıra dokununca lisans metni açılır.
struct OpenSourceLicensesPage: View {
    let onOpen: (OpenSourceLicense) -> Void
    let onBack: () -> Void
    let onClose: () -> Void

    var body: some View {
        ScrollView {
            SettingsCard {
                ForEach(OpenSourceLicense.all) { license in
                    if license != OpenSourceLicense.all.first {
                        InsetDivider()
                    }
                    SettingsRow(title: Text(verbatim: license.name)) { onOpen(license) }
                }
            }
            .settingsContent()
        }
        .settingsPage(Text("settings.licenses", bundle: .onsarj), onBack: onBack, onClose: onClose)
    }
}
