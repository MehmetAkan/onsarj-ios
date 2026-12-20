import DesignSystem
import Localization
import SwiftUI

/// Kaydın adını düzenleme modalı (`ValueEditSheet`); yerler ve planlar için aynıdır. "Kaydet" ad geçersizse ya da
/// değişmediyse pasiftir; çok uzun ad ve başarısız kayıt hata metni olarak alanın altında görünür; modal açık kalır.
struct SavedRenameSheet: View {
    /// Düzenlenen kaydın adı ve kurallar.
    struct Target: Identifiable {
        let id: String
        let name: String
        let maximumLength: Int
        /// `saved.plans` ya da `saved.places`; `.nameInvalid` metni buradan gelir.
        let textPrefix: String
        let validName: (String) -> String?
        /// Yeni adı kaydeder; başarısızsa hata metnini döner.
        let save: (String) async -> String?
    }

    let target: Target
    let onDone: () -> Void

    @State private var text: String
    @State private var errorText: String?

    init(target: Target, onDone: @escaping () -> Void) {
        self.target = target
        self.onDone = onDone
        _text = State(initialValue: target.name)
    }

    private var canSave: Bool {
        guard let name = target.validName(text) else { return false }
        return name != target.name
    }

    /// Sunucunun hatası ya da çok uzun ad.
    private var shownError: String? {
        if let errorText { return errorText }
        let length = text.trimmingCharacters(in: .whitespacesAndNewlines).count
        guard length > target.maximumLength else { return nil }
        return SavedText.format("\(target.textPrefix).nameInvalid", target.maximumLength)
    }

    var body: some View {
        ValueEditSheet(
            title: Text("saved.plans.rename", bundle: .onsarj),
            text: $text,
            content: .text,
            errorText: shownError,
            canSave: canSave,
            saveTitleKey: "common.save",
            bundle: .onsarj
        ) {
            errorText = await target.save(text)
            if errorText == nil { onDone() }
        }
        .onChange(of: text) { errorText = nil }
    }
}
