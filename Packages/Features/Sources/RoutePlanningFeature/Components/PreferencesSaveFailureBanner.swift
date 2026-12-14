import DesignSystem
import Localization
import SwiftUI

/// Tercih saklanamadığında ekranın altında "Değişiklik kaydedilemedi" şeridi (`NoticeBanner`); ekran o sırada son
/// saklanan hale dönmüştür (`RoutePreferencesModel.saveFailure`).
struct PreferencesSaveFailureBanner: ViewModifier {
    let model: RoutePreferencesModel

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let failure = model.saveFailure {
                NoticeBanner(
                    message: String(localized: "common.saveFailed", bundle: .onsarj), id: failure,
                    closeLabel: Text("common.close", bundle: .onsarj), onDismiss: model.dismissSaveFailure
                )
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.bottom, Spacing.lg)
            }
        }
    }
}

extension View {
    /// Tercih saklanamadığında şerit gösterir.
    func preferencesSaveFailure(_ model: RoutePreferencesModel) -> some View {
        modifier(PreferencesSaveFailureBanner(model: model))
    }
}
