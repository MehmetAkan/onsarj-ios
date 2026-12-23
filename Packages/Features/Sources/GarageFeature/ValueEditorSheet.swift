import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Araç ayarlarının tek değer düzenleme modalı: hedefin (`ValueEditTarget`) değerini, birimini ve doğrulamasını
/// DesignSystem'deki kabuğa (`ValueEditSheet`) verir. "Kaydet" değer geçersizse veya değişmemişse pasiftir; yarım
/// yazılmış bir sayı kaydedilmez. Backend'in reddettiği alan (`serverError`) aynı hata satırında gösterilir; metin
/// değişince `onEdit` ile temizlenir.
struct ValueEditorSheet: View {
    let target: ValueEditTarget
    let serverError: VehicleRepositoryError.Field?
    let onEdit: () -> Void
    let onSave: (ValueEditor) async -> Void

    @State private var editor: ValueEditor

    init(
        target: ValueEditTarget,
        vehicle: Vehicle,
        locale: Locale = .current,
        serverError: VehicleRepositoryError.Field? = nil,
        onEdit: @escaping () -> Void = {},
        onSave: @escaping (ValueEditor) async -> Void
    ) {
        self.target = target
        self.serverError = serverError
        self.onEdit = onEdit
        self.onSave = onSave
        _editor = State(initialValue: target.editor(for: vehicle, locale: locale))
    }

    private var errorText: String? {
        GarageText.rangeError(editor) ?? serverError.map { GarageText.serverFieldError($0, editor: editor) }
    }

    var body: some View {
        ValueEditSheet(
            title: Text(target.titleKey, bundle: .onsarj),
            text: $editor.text,
            unit: target.unitKey.map { Text($0, bundle: .onsarj) },
            content: editor.kind.fieldContent,
            errorText: errorText,
            canSave: editor.canSave,
            saveTitleKey: "common.save",
            bundle: .onsarj
        ) {
            await onSave(editor)
        }
        .onChange(of: editor.text) { onEdit() }
    }
}
