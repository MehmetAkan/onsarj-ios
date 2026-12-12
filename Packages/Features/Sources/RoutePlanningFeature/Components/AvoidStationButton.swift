import DesignSystem
import Localization
import SwiftUI

/// "Bu istasyondan kaçın": kırmızı simge, normal metin. Onay penceresini açar
/// (`avoidStationConfirmation(isPresented:onAvoid:)`); "Alternatif istasyonlar" ve "Haritada plan" sayfalarında aynı.
struct AvoidStationButton: View {
    let action: () -> Void

    var body: some View {
        SecondaryButton(
            "routePlanning.editStop.avoid", icon: .avoidStation, iconColor: Theme.textError, bundle: .onsarj,
            action: action
        )
        .accessibilityIdentifier("routePlanning.editStop.avoid")
    }
}

extension View {
    /// Kaçınma onayı: "Yalnızca bu yolculukta" (`onAvoid(false)`), "Her zaman" (`onAvoid(true)`) veya vazgeç.
    func avoidStationConfirmation(
        isPresented: Binding<Bool>, onAvoid: @escaping (_ permanently: Bool) -> Void
    )
        -> some View
    {
        confirmationDialog(
            Text("routePlanning.editStop.avoid.dialogTitle", bundle: .onsarj),
            isPresented: isPresented,
            titleVisibility: .visible
        ) {
            Button {
                onAvoid(false)
            } label: {
                Text("routePlanning.editStop.avoid.thisTrip", bundle: .onsarj)
            }
            Button {
                onAvoid(true)
            } label: {
                Text("routePlanning.editStop.avoid.always", bundle: .onsarj)
            }
            Button(role: .cancel) {
            } label: {
                Text("common.cancel", bundle: .onsarj)
            }
        }
    }
}
