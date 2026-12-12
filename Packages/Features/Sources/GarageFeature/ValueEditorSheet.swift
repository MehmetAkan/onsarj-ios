import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Araç ayarlarının tek değer düzenleme modalı: hedefin (`ValueEditTarget`) değerini, birimini ve doğrulamasını
/// DesignSystem'deki kabuğa (`ValueEditSheet`) verir. "Kaydet" değer geçersizse veya değişmemişse pasiftir; yarım
/// yazılmış bir sayı kaydedilmez.
struct ValueEditorSheet: View {
    let target: ValueEditTarget
    let onSave: (ValueEditor) async -> Void

    @State private var editor: ValueEditor

    init(
        target: ValueEditTarget,
        vehicle: Vehicle,
        locale: Locale = .current,
        onSave: @escaping (ValueEditor) async -> Void
    ) {
        self.target = target
        self.onSave = onSave
        _editor = State(initialValue: target.editor(for: vehicle, locale: locale))
    }

    var body: some View {
        ValueEditSheet(
            title: Text(target.titleKey, bundle: .onsarj),
            text: $editor.text,
            unit: target.unitKey.map { Text($0, bundle: .onsarj) },
            content: editor.kind.fieldContent,
            errorText: GarageText.rangeError(editor),
            canSave: editor.canSave,
            saveTitleKey: "common.save",
            bundle: .onsarj
        ) {
            await onSave(editor)
        }
    }
}
