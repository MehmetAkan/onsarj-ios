#if canImport(UIKit)
import SwiftUI

/// Tek değer düzenleme modalının kabuğu: başlık, giriş alanı (birimli veya birimsiz), hata satırı ve "Kaydet".
///
/// Sistem `.sheet`'i olarak, içeriğin yüksekliğinde açılır. Açılınca alan odaklanır; `selectsAllOnFocus` ile mevcut
/// değer seçili gelir. Kabuk doğrulama yapmaz ve neyin düzenlendiğini bilmez: metni, "kaydedilebilir mi" bilgisini ve
/// hata metnini dışarıdan alır. Doğrulama kuralları ve düzenleme hedefleri özelliklerde kalır (ör. araç ayarları,
/// hesap). "Kaydet" `canSave` yanlışken ve kayıt sürerken pasiftir.
///
/// Dosyanın tamamı iOS'a özeldir (CLAUDE.md 6.8, üçüncü durum): `ValueField`'ı kullanır.
public struct ValueEditSheet: View {
    private let title: Text
    @Binding private var text: String
    private let unit: Text?
    private let content: ValueField.Content
    private let errorText: String?
    private let canSave: Bool
    private let saveTitleKey: LocalizedStringKey
    private let bundle: Bundle?
    private let selectsAllOnFocus: Bool
    private let onSave: () async -> Void

    @State private var height: CGFloat = 0
    @State private var isSaving = false
    @FocusState private var isFocused: Bool

    /// - Parameters:
    ///   - title: Başlık; alanın etiketi de budur.
    ///   - text: Düzenlenen metin.
    ///   - unit: Alanın sağındaki birim; `nil` ise yok.
    ///   - content: Alanın içerik türü.
    ///   - errorText: Hata satırı; `nil` ise yok.
    ///   - canSave: Değer geçerli ve değişmiş mi.
    ///   - saveTitleKey: "Kaydet" düğmesinin String Catalog anahtarı.
    ///   - bundle: Metnin bulunduğu paket; özellik modülleri `.onsarj` verir.
    ///   - selectsAllOnFocus: Açılınca mevcut değer seçili gelir.
    ///   - onSave: "Kaydet"e dokunuldu; kayıt bitince modalı kapatmak çağıranın işidir.
    public init(
        title: Text,
        text: Binding<String>,
        unit: Text? = nil,
        content: ValueField.Content,
        errorText: String?,
        canSave: Bool,
        saveTitleKey: LocalizedStringKey,
        bundle: Bundle?,
        selectsAllOnFocus: Bool = true,
        onSave: @escaping () async -> Void
    ) {
        self.title = title
        _text = text
        self.unit = unit
        self.content = content
        self.errorText = errorText
        self.canSave = canSave
        self.saveTitleKey = saveTitleKey
        self.bundle = bundle
        self.selectsAllOnFocus = selectsAllOnFocus
        self.onSave = onSave
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            title
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            ValueField(
                label: title,
                text: $text,
                unit: unit,
                content: content,
                errorText: errorText,
                isFocused: $isFocused,
                selectsAllOnFocus: selectsAllOnFocus
            )
            PrimaryButton(saveTitleKey, bundle: bundle) {
                isSaving = true
                Task {
                    await onSave()
                    isSaving = false
                }
            }
            .disabled(!canSave || isSaving)
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.xl)
        .padding(.bottom, Spacing.lg)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { height = $0 }
        .frame(maxHeight: .infinity, alignment: .top)
        .presentationDetents(height > 0 ? [.height(height)] : [.medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.backgroundSheet)
        .task { isFocused = true }
    }
}
#endif
