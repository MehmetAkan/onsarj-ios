import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Hesabı oluştur"un altındaki tek satırlık not: düğmeye dokunmanın kullanım şartlarını kabul etmek ve aydınlatma
/// metnini okumuş olmak anlamına geldiğini, belgelerin bağlantılarıyla söyler.
///
/// Bağlantılar metnin içindedir (String Catalog'da Markdown). Metindeki adresler yer tutucudur
/// (`onsarj-legal://<tür>`); dokununca yapılandırmadaki belgenin adresine çevrilip uygulama içinde açılır.
struct SignUpConsentNotice: View {
    let documents: [LegalDocument]

    @Environment(\.openURL) private var openURL

    var body: some View {
        Text("consent.signup.notice", bundle: .onsarj)
            .font(Typography.caption)
            .foregroundStyle(Theme.textSecondary)
            .tint(Theme.textPrimary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .environment(\.openURL, OpenURLAction(handler: open))
            .accessibilityIdentifier("consent.notice")
    }

    private func open(_ placeholder: URL) -> OpenURLAction.Result {
        guard let document = Self.document(for: placeholder, in: documents) else { return .discarded }
        openURL(document.url)
        return .handled
    }

    /// Yer tutucu adresin gösterdiği belge: `onsarj-legal://terms` → kullanım şartları.
    static func document(for placeholder: URL, in documents: [LegalDocument]) -> LegalDocument? {
        guard placeholder.scheme == "onsarj-legal", let host = placeholder.host(),
            let kind = ConsentKind(rawValue: host)
        else { return nil }
        return documents.first { $0.kind == kind }
    }
}
