import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Planı kaydetmeden önce ad soran modal (`ValueEditSheet`). Ad güzergâhla dolu gelir ("Antalya → Gaziantep");
/// "Kaydet" ad boşsa ya da çok uzunsa pasiftir. Kayıt başarısızsa hata metni alanın altında görünür ve modal açık
/// kalır; başarılıysa `onDone` modalı kapatır.
struct PlanSaveSheet: View {
    let onSave: (String) async -> String?
    let onDone: () -> Void

    @State private var text: String
    @State private var errorText: String?

    init(defaultName: String, onSave: @escaping (String) async -> String?, onDone: @escaping () -> Void) {
        self.onSave = onSave
        self.onDone = onDone
        _text = State(initialValue: String(defaultName.prefix(SavedPlan.maximumNameLength)))
    }

    private var shownError: String? {
        if let errorText { return errorText }
        let length = text.trimmingCharacters(in: .whitespacesAndNewlines).count
        return length > SavedPlan.maximumNameLength ? PlanSaveModel.message(for: .invalidName) : nil
    }

    var body: some View {
        ValueEditSheet(
            title: Text("routePlanning.save.nameTitle", bundle: .onsarj),
            text: $text,
            content: .text,
            errorText: shownError,
            canSave: SavedPlan.validName(text) != nil,
            saveTitleKey: "common.save",
            bundle: .onsarj
        ) {
            errorText = await onSave(text)
            if errorText == nil { onDone() }
        }
        .onChange(of: text) { errorText = nil }
    }
}
