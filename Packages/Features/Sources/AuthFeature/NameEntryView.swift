import DesignSystem
import Localization
import OnsarjCore
import SwiftUI

/// Ad ve soyad ekranı: kayıt akışının son adımı, SMS kodu doğrulandıktan sonra gelir.
///
/// Profil sayfalarının diliyle: üstte solan marka deseni (`BrandPatternBackdrop`), ortada ad yazıldıkça baş harfleri
/// gösteren nötr rozet, ortalanmış başlık ve açıklama, altında etiketli hap biçimli "Ad" ve "Soyad" alanları. Altta
/// "Hesabı oluştur" düğmesi ve şartların kabul edildiğini söyleyen bağlantılı not (`SignUpConsentNotice`) durur.
///
/// **Bu ekrandan geri dönülemez ve ekran kapatılamaz.** Oturum artık kayıtlıdır ve ad girilmeden akış bitmez (K-30);
/// kod tek kullanımlıktır. Ekran akışın köküne geçer, üst çubuk yoktur ve modal aşağı çekilerek kapanmaz. Uygulama bu
/// adımda kapanırsa açılışta yine bu ekran gösterilir.
struct NameEntryView: View {
    private enum Field {
        case first
        case last
    }

    @State private var model: NameEntryModel
    @FocusState private var focusedField: Field?
    @Environment(\.locale) private var locale
    /// Rozet yazıyla büyür (CLAUDE.md 6.7, `@ScaledMetric` istisnası).
    @ScaledMetric(relativeTo: .largeTitle) private var badgeSize = Spacing.xxxl * 2

    init(model: NameEntryModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            content
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollClipDisabled()
        .safeAreaInset(edge: .bottom) {
            bottomBar
        }
        .background(Theme.backgroundPrimary.ignoresSafeArea())
        .hidesNavigationBar()
        .onAppear {
            focusedField = .first
        }
        .task { await model.agreement?.load() }
        .statusToast(
            model.saveFailure.map {
                StatusToast(
                    .error, message: String(localized: "signup.name.error.saveFailed", bundle: .onsarj), id: $0)
            },
            placement: SignInStepChrome().toastPlacement,
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissSaveFailure
        )
    }

    private var content: some View {
        VStack(spacing: Spacing.xxl) {
            header
            fields
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.bottom, Spacing.lg)
    }

    private var header: some View {
        VStack(spacing: Spacing.lg) {
            badge
                .padding(.top, Spacing.xxxl)
            VStack(spacing: Spacing.sm) {
                Text("signup.name.title", bundle: .onsarj)
                    .font(Typography.title)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("signup.name.body", bundle: .onsarj)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .background(alignment: .top) {
            // Desen durum çubuğunun arkasına da uzanır; kaydırma alanı kırpmadığı için (`scrollClipDisabled`)
            // güvenli alanın üstüne taşar.
            BrandPatternBackdrop()
                .padding(.horizontal, -Spacing.screenMargin)
                .padding(.top, -(Spacing.xxxl + Spacing.xl))
        }
    }

    /// Ad yazıldıkça baş harfler belirir; ad boşken kişi simgesi durur.
    private var badge: some View {
        let initials = NameInitials.initials(of: model.firstName + " " + model.lastName, locale: locale)
        return ZStack {
            Circle().fill(Self.badgeGradient)
            if initials.isEmpty {
                AppIcon.person.font(Typography.display)
            } else {
                Text(verbatim: initials).font(Typography.display)
            }
        }
        .foregroundStyle(Theme.onAvatar)
        .frame(width: badgeSize, height: badgeSize)
        .overlay(Circle().strokeBorder(Theme.avatarBorder))
        .padding(Spacing.xs)
        .background(Theme.backgroundPrimary, in: Circle())
        .animation(.snappy, value: initials.isEmpty)
        .accessibilityHidden(true)
    }

    private static let badgeGradient = LinearGradient(
        colors: [Theme.avatarGradientStart, Theme.avatarGradientEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    private var fields: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            field("signup.name.placeholder.first", prompt: "signup.name.prompt.first", text: firstName, field: .first)
            field("signup.name.placeholder.last", prompt: "signup.name.prompt.last", text: lastName, field: .last)

            if model.isTooLong {
                Text(verbatim: tooLongMessage)
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textError)
                    .padding(.horizontal, Spacing.lg)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// Etiketli hap alan. Otomatik düzeltme kapalıdır: isimleri "düzelterek" bozar. SwiftUI'da akıllı tırnağı
    /// ayrıca kapatan bir değiştirici yoktur. VoiceOver etiketi alanın kendi etiketidir; üstteki yazı gizlenir.
    private func field(
        _ labelKey: LocalizedStringKey,
        prompt promptKey: LocalizedStringKey,
        text: Binding<String>,
        field: Field
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(labelKey, bundle: .onsarj)
                .font(Typography.secondary.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, Spacing.lg)
                .accessibilityHidden(true)
            input(labelKey, prompt: promptKey, text: text, field: field)
        }
    }

    private func input(
        _ labelKey: LocalizedStringKey,
        prompt promptKey: LocalizedStringKey,
        text: Binding<String>,
        field: Field
    ) -> some View {
        TextField(
            text: text,
            prompt: Text(promptKey, bundle: .onsarj).foregroundStyle(Theme.textPlaceholder)
        ) {
            Text(labelKey, bundle: .onsarj)
        }
        .font(Typography.body)
        .foregroundStyle(Theme.textPrimary)
        .textContentType(field == .first ? .givenName : .familyName)
        .textInputAutocapitalization(.words)
        .autocorrectionDisabled()
        .submitLabel(field == .first ? .next : .done)
        .focused($focusedField, equals: field)
        .onSubmit { focusedField = field == .first ? .last : nil }
        .frame(minHeight: Spacing.minTapTarget)
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.xs)
        .background(Theme.backgroundCard, in: Capsule())
        // Yer tutucu verilince alanın etiketi VoiceOver'a geçmez; etiket açıkça verilir.
        .accessibilityLabel(Text(labelKey, bundle: .onsarj))
    }

    /// Klavyenin üstünde kalır: `safeAreaInset` klavye açıldığında yukarı taşınır.
    private var bottomBar: some View {
        VStack(spacing: Spacing.md) {
            PrimaryButton("signup.name.action.create", bundle: .onsarj) {
                Task { await model.save() }
            }
            .disabled(!model.canContinue)

            if let documents = model.agreement?.required, !documents.isEmpty {
                SignUpConsentNotice(documents: documents)
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.sm)
        .background(Theme.backgroundPrimary)
    }

    private var firstName: Binding<String> {
        Binding(get: { model.firstName }, set: { model.updateFirstName($0) })
    }

    private var lastName: Binding<String> {
        Binding(get: { model.lastName }, set: { model.updateLastName($0) })
    }

    private var tooLongMessage: String {
        String.localizedStringWithFormat(
            String(localized: "signup.name.error.tooLong", bundle: .onsarj), NameEntryModel.maxLength)
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi (iPhone SE ve Pro Max × Large ve xxxLarge), boş ve dolu alanlarla, rıza notuyla;
/// ayrıca her durumun koyu tema görünümü.
struct NameEntryViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private struct PreviewState {
        let name: String
        let firstName: String
        let lastName: String
    }

    private static let states = [
        PreviewState(name: "boş", firstName: "", lastName: ""),
        PreviewState(name: "dolu", firstName: "Ayşe Nur", lastName: "O'Connor-Yılmaz"),
    ]

    static var previews: some View {
        ForEach(states, id: \.name) { state in
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    screen(state)
                        .dynamicTypeSize(typeSize)
                        .previewDevice(PreviewDevice(rawValue: device))
                        .previewDisplayName("\(device) · \(typeSize) · \(state.name)")
                }
            }

            screen(state)
                .preferredColorScheme(.dark)
                .previewDevice(PreviewDevice(rawValue: devices[1]))
                .previewDisplayName("\(devices[1]) · koyu · \(state.name)")
        }
    }

    @MainActor
    private static func screen(_ state: PreviewState) -> some View {
        NavigationStack {
            NameEntryView(
                model: NameEntryModel(
                    firstName: state.firstName, lastName: state.lastName,
                    agreement: ConsentAgreementModel(services: PreviewConsentSources.services)
                ) { _ in true })
        }
    }
}
#endif
