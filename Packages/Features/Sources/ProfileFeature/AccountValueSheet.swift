import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Hesap alanının (ad soyad, e-posta) değer modalı: doğrulamayı `AccountFieldEditor`'den alır ve DesignSystem'deki
/// kabuğa (`ValueEditSheet`) verir. E-posta alanı boş kaydedilirse e-posta kaldırılır.
struct AccountValueSheet: View {
    let onSave: (String) async -> Void

    @State private var editor: AccountFieldEditor

    init(field: AccountField, account: UserAccount, onSave: @escaping (String) async -> Void) {
        self.onSave = onSave
        _editor = State(initialValue: AccountFieldEditor(field: field, initialValue: field.value(in: account)))
    }

    var body: some View {
        ValueEditSheet(
            title: Text(editor.field.titleKey, bundle: .onsarj),
            text: $editor.text,
            content: editor.field.content,
            errorText: editor.showsError ? errorText : nil,
            canSave: editor.canSave,
            saveTitleKey: "common.save",
            bundle: .onsarj
        ) {
            await onSave(editor.trimmed)
        }
    }

    private var errorText: String {
        switch editor.field {
        case .name:
            let range = UserAccount.nameLengthRange
            let format = String(localized: "account.name.error", bundle: .onsarj)
            return String.localizedStringWithFormat(format, range.lowerBound, range.upperBound)
        case .email:
            return String(localized: "account.email.error", bundle: .onsarj)
        }
    }
}
