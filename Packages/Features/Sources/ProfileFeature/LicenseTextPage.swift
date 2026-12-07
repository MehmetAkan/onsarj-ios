import DesignSystem
import SwiftUI

/// Bir paketin lisans metni. Uzun metin paragraf paragraf, tembel bir listede çizilir; metin seçilebilir.
struct LicenseTextPage: View {
    let license: OpenSourceLicense
    let onBack: () -> Void
    let onClose: () -> Void

    @State private var paragraphs: [String] = []

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.md) {
                ForEach(paragraphs.indices, id: \.self) { index in
                    Text(verbatim: paragraphs[index])
                }
            }
            .font(Typography.caption)
            .foregroundStyle(Theme.textPrimary)
            .textSelection(.enabled)
            .settingsContent()
        }
        .settingsPage(Text(verbatim: license.name), onBack: onBack, onClose: onClose)
        .task {
            let license = license
            paragraphs =
                await Task.detached {
                    license.text().map(OpenSourceLicense.paragraphs(of:)) ?? []
                }
                .value
        }
    }
}
