import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// "Şartlar güncellendi" onayı: kullanıcının güncel sürümünü kabul etmediği zorunlu belgeler (şartlar, aydınlatma)
/// varsa açılışta bir kez gösterilir.
///
/// Kapatılamaz: kullanıcı ya kabul eder ya da hesaptan çıkar. Belgeler uygulama içinde açılır (`openURL`). Kayıt
/// başarısızsa hata bildirimi gösterilir ve ekranda kalınır.
public struct ConsentUpdateView: View {
    @State private var model: ConsentUpdateModel
    @Environment(\.openURL) private var openURL
    private let onAccepted: () -> Void
    private let onSignOut: () async -> Bool

    /// - Parameters:
    ///   - documents: Kabul bekleyen belgeler (`ConsentServices.pendingDocuments()`).
    ///   - repository: Kabulün kaydedileceği yer.
    ///   - onAccepted: Kabul kaydedildi; ekran kapanır.
    ///   - onSignOut: Kullanıcı kabul etmeden hesaptan çıkmak istedi; çıkış başarılıysa `true` (ekranı çağıran
    ///     kapatır).
    public init(
        documents: [LegalDocument],
        repository: any ConsentRepository,
        onAccepted: @escaping () -> Void,
        onSignOut: @escaping () async -> Bool
    ) {
        _model = State(initialValue: ConsentUpdateModel(documents: documents, repository: repository))
        self.onAccepted = onAccepted
        self.onSignOut = onSignOut
    }

    public var body: some View {
        ScrollView {
            content
        }
        .safeAreaInset(edge: .bottom) { actions }
        .background(Theme.backgroundPrimary.ignoresSafeArea())
        .interactiveDismissDisabled()
        .statusToast(
            model.failure.map { StatusToast(.error, message: Self.message(for: $0.kind), id: $0.id) },
            placement: .top,
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissFailure
        )
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            IconBadge(image: AppIcon.settingsPrivacy.image)
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("consent.update.title", bundle: .onsarj)
                    .font(Typography.title)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("consent.update.body", bundle: .onsarj)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: Spacing.sm) {
                ForEach(model.documents, id: \.kind) { document in
                    documentRow(document)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.xxl)
    }

    private func documentRow(_ document: LegalDocument) -> some View {
        Button {
            openURL(document.url)
        } label: {
            HStack(spacing: Spacing.md) {
                Text(Self.linkKey(document.kind), bundle: .onsarj)
                    .font(Typography.body)
                    .foregroundStyle(Theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                AppIcon.externalLink
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.lg)
            .frame(minHeight: Spacing.minTapTarget + Spacing.sm)
            .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isLink)
    }

    private static func linkKey(_ kind: ConsentKind) -> LocalizedStringKey {
        switch kind {
        case .terms: "consent.link.terms"
        case .privacy: "consent.link.privacy"
        case .marketing: "consent.link.marketing"
        }
    }

    private static func message(for kind: ConsentUpdateModel.Failure.Kind) -> String {
        switch kind {
        case .accept: String(localized: "consent.update.error", bundle: .onsarj)
        case .signOut: String(localized: "account.failure.signOut", bundle: .onsarj)
        }
    }

    private var actions: some View {
        VStack(spacing: Spacing.sm) {
            PrimaryButton("consent.update.accept", bundle: .onsarj) {
                Task { if await model.accept() { onAccepted() } }
            }
            .disabled(model.isSaving)
            SecondaryButton("consent.update.signOut", bundle: .onsarj) {
                Task { await model.signOut(onSignOut) }
            }
            .disabled(model.isSaving)
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.sm)
        .background(Theme.backgroundPrimary)
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi: iPhone SE ve Pro Max × Large ve xxxLarge; ayrıca koyu tema.
struct ConsentUpdateViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]

    static var previews: some View {
        Group {
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    screen
                        .dynamicTypeSize(typeSize)
                        .previewDevice(PreviewDevice(rawValue: device))
                        .previewDisplayName("\(device) · \(typeSize)")
                }
            }
            screen
                .preferredColorScheme(.dark)
                .previewDevice(PreviewDevice(rawValue: devices[1]))
                .previewDisplayName("\(devices[1]) · koyu")
        }
    }

    @MainActor
    private static var screen: some View {
        ConsentUpdateView(
            documents: PreviewConsentSources.documents.filter(\.kind.isRequired),
            repository: PreviewConsentSources.Repository(), onAccepted: {}, onSignOut: { true })
    }
}
#endif
