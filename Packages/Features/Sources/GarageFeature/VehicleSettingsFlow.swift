import OnsarjDomain
import SwiftUI

/// Araç ayarları sayfalarının ortak yönlendirmesi; gezinme kabından bağımsızdır.
///
/// İki kap aynı sayfaları bununla çizer: kendi yığınını kuran `VehicleSettingsView` (ana sayfadan açılan modal) ve
/// başka bir özelliğin yığınında açılan `GarageHostedFlow`. Kaplar yalnızca yığının sahibinde ayrışır.
@MainActor
struct VehicleSettingsFlow {
    enum Destination: Hashable {
        case profiles
        /// `nil`: yeni profil.
        case profileForm(DrivingProfile.ID?)
    }

    let model: VehicleSettingsModel
    let push: (Destination) -> Void
    let pop: () -> Void
    let onClose: () -> Void
    /// Araç silindi; kap ne yapacağına kendisi karar verir (modalı kapatır veya ev sahibinin listesine döner).
    let onDeleted: () -> Void

    /// - Parameters:
    ///   - onBack: `nil` ise sayfa yığının köküdür, geri oku yoktur.
    ///   - onEdit: Bir değere dokunuldu; kap değer modalını açar.
    func settings(onBack: (() -> Void)?, onEdit: @escaping (ValueEditTarget) -> Void) -> some View {
        VehicleSettingsPage(
            model: model, onEdit: onEdit, onOpen: push, onBack: onBack, onClose: onClose, onDeleted: onDeleted)
    }

    @ViewBuilder
    func destination(_ destination: Destination) -> some View {
        switch destination {
        case .profiles:
            DrivingProfilesView(
                model: model,
                onOpen: { push(.profileForm($0)) },
                onBack: pop,
                onClose: onClose
            )
        case .profileForm(let profileID):
            if let vehicle = model.vehicle {
                DrivingProfileFormView(
                    model: model,
                    vehicle: vehicle,
                    profile: vehicle.drivingProfiles.first { $0.id == profileID },
                    onDone: pop,
                    onClose: onClose
                )
            }
        }
    }
}

extension View {
    /// Araç ayarlarının değer modalı: hedef seçilince açılır, kaydedilince kapanır. Backend alanı reddederse açık
    /// kalır ve hatayı kendi hata satırında gösterir; diğer hatalarda kapanır, hata bildirim şeridinde görünür.
    func vehicleValueEditor(_ target: Binding<ValueEditTarget?>, model: VehicleSettingsModel) -> some View {
        sheet(item: target, onDismiss: model.clearValueFieldError) { editTarget in
            if let vehicle = model.vehicle {
                ValueEditorSheet(
                    target: editTarget, vehicle: vehicle, serverError: model.valueFieldError,
                    onEdit: model.clearValueFieldError
                ) { editor in
                    let saved = await model.save(editTarget, editor: editor)
                    if saved || model.valueFieldError == nil {
                        target.wrappedValue = nil
                    }
                }
            }
        }
    }
}
