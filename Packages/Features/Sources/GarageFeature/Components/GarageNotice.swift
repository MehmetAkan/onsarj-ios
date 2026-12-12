import DesignSystem
import Foundation
import Localization
import SwiftUI

/// Garaj ekranlarının altında kısa süre görünen bildirim. Her bildirimin kimliği yenidir; aynı bildirim
/// art arda da gösterilir.
struct GarageNotice: Equatable, Identifiable {
    enum Kind: Equatable {
        /// Yazma başarısız; ekrandaki değer eski haline döndü.
        case saveFailed
        /// Son konnektör kaldırılmak istendi.
        case connectorRequired
        /// Katalogdan araç eklenemedi.
        case addFailed
    }

    let id = UUID()
    let kind: Kind

    fileprivate var message: String {
        let key =
            switch kind {
            case .saveFailed: "common.saveFailed"
            case .connectorRequired: "vehicleSettings.connectorRequired"
            case .addFailed: "garage.addFailed"
            }
        return GarageText.localized(key)
    }
}

extension View {
    /// Varsa bildirimi ekranın altında ortak bildirim şeridiyle (`NoticeBanner`) gösterir.
    func garageNotice(_ notice: GarageNotice?, onDismiss: @escaping () -> Void) -> some View {
        overlay(alignment: .bottom) {
            if let notice {
                NoticeBanner(
                    message: notice.message, id: notice.id, closeLabel: Text("common.close", bundle: .onsarj),
                    onDismiss: onDismiss
                )
                .padding(.horizontal, Spacing.screenMargin)
                .padding(.bottom, Spacing.lg)
            }
        }
    }
}
