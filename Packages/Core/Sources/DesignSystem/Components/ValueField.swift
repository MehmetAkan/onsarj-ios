#if canImport(UIKit)
import SwiftUI
import UIKit

/// Değer giriş alanı: metin, sağında isteğe bağlı birim ve altında hata satırı.
///
/// Değer modalında (`ValueEditSheet`) ve formlarda (ör. sürüş profili) kullanılır. Doğrulamayı alan yapmaz: hata
/// metnini dışarıdan alır (`nil` ise hata yok). Klavye, otomatik düzeltme ve büyük harf davranışı içerik türünden
/// gelir. `selectsAllOnFocus` açıkken alan odaklanınca mevcut değer seçili gelir; yazmaya başlayınca yerine geçer.
///
/// Dosyanın tamamı iOS'a özeldir (CLAUDE.md 6.8, üçüncü durum): klavye türü ve metin alanı olayları yalnızca iOS'ta
/// vardır.
public struct ValueField: View {
    /// Alanın içeriği; klavyeyi ve yazım yardımlarını belirler.
    public enum Content: Sendable, Equatable {
        /// Ondalıklı sayı.
        case decimal
        /// Tam sayı.
        case integer
        /// Serbest metin (ör. araç adı); otomatik düzeltme açık.
        case text
        /// Kişi adı; kelime başları büyük, otomatik düzeltme kapalı.
        case personName
        /// E-posta adresi; büyük harf ve otomatik düzeltme kapalı.
        case emailAddress
    }

    private let label: Text
    @Binding private var text: String
    private let unit: Text?
    private let content: Content
    private let errorText: String?
    private let isFocused: FocusState<Bool>.Binding
    private let selectsAllOnFocus: Bool

    /// - Parameters:
    ///   - label: Alanın etiketi (yer tutucu ve VoiceOver).
    ///   - text: Alanın metni.
    ///   - unit: Sağdaki birim (ör. "km/h"); `nil` ise yok.
    ///   - content: İçerik türü.
    ///   - errorText: Alanın altındaki hata satırı; `nil` ise satır yok.
    ///   - isFocused: Odak bağı.
    ///   - selectsAllOnFocus: Odaklanınca mevcut değeri seçer.
    public init(
        label: Text,
        text: Binding<String>,
        unit: Text? = nil,
        content: Content,
        errorText: String?,
        isFocused: FocusState<Bool>.Binding,
        selectsAllOnFocus: Bool = false
    ) {
        self.label = label
        _text = text
        self.unit = unit
        self.content = content
        self.errorText = errorText
        self.isFocused = isFocused
        self.selectsAllOnFocus = selectsAllOnFocus
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(spacing: Spacing.sm) {
                TextField(text: $text) { label }
                    .keyboardType(keyboardType)
                    .textContentType(textContentType)
                    .textInputAutocapitalization(capitalization)
                    .autocorrectionDisabled(content != .text)
                    .focused(isFocused)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.vertical, Spacing.md)
                if let unit {
                    unit
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityHidden(true)
                }
            }
            .font(Typography.body)
            .padding(.horizontal, Spacing.lg)
            .frame(minHeight: Spacing.minTapTarget)
            .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.field))
            .overlay {
                if errorText != nil {
                    RoundedRectangle(cornerRadius: Radius.field).strokeBorder(Theme.borderError)
                }
            }
            if let errorText {
                Text(verbatim: errorText)
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textError)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { note in
            guard selectsAllOnFocus, let field = note.object as? UITextField else { return }
            Task { @MainActor in field.selectAll(nil) }
        }
    }

    private var keyboardType: UIKeyboardType {
        switch content {
        case .decimal: .decimalPad
        case .integer: .numberPad
        case .text, .personName: .default
        case .emailAddress: .emailAddress
        }
    }

    private var textContentType: UITextContentType? {
        switch content {
        case .decimal, .integer, .text: nil
        case .personName: .name
        case .emailAddress: .emailAddress
        }
    }

    /// `nil`: sistemin varsayılanı.
    private var capitalization: TextInputAutocapitalization? {
        switch content {
        case .decimal, .integer, .text: nil
        case .personName: .words
        case .emailAddress: .never
        }
    }
}
#endif
