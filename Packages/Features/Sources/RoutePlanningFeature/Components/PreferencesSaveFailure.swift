import DesignSystem
import Localization
import SwiftUI

extension View {
    /// Tercih saklanamadığında sayfanın üstünde kırmızı "Değişiklik kaydedilemedi" bildirimi (`StatusToast`); ekran o
    /// sırada son saklanan hale dönmüştür (`RoutePreferencesModel.saveFailure`).
    /// - Parameter leadingButton: Sayfanın üst çubuğunda geri oku var mı; bildirim okun sağına oturur.
    func preferencesSaveFailure(_ model: RoutePreferencesModel, leadingButton: Bool) -> some View {
        statusToast(
            model.saveFailure.map {
                StatusToast(.error, message: String(localized: "common.saveFailed", bundle: .onsarj), id: $0)
            },
            placement: .modalHeader(leadingButton: leadingButton),
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissSaveFailure
        )
    }
}
