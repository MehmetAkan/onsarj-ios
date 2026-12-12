import SwiftUI

/// Ekranın altında kısa süre görünen bildirim şeridi ("Değişiklik kaydedilemedi", "ZES yerine Trugo · +4 dk").
///
/// Metni VoiceOver'a duyurur ve `visibleDuration` sonra `onDismiss` ile kapanır. **VoiceOver açıkken kendiliğinden
/// kapanmaz:** kullanıcı şeridi ve eylemini bulabilsin diye kapatma düğmesi görünür, şerit onunla kapanır.
/// İsteğe bağlı eylem ("Geri al") metnin sağında durur; dokununca eylem çalışır, şeridi kapatmak çağıranın işidir.
///
/// `id` değişince (aynı metin art arda gösterilse de) süre baştan başlar ve metin yeniden duyurulur.
public struct NoticeBanner: View {
    /// Şeridin eylemi.
    public struct Action {
        let title: Text
        let accessibilityIdentifier: String
        let perform: () -> Void

        public init(_ title: Text, accessibilityIdentifier: String, perform: @escaping () -> Void) {
            self.title = title
            self.accessibilityIdentifier = accessibilityIdentifier
            self.perform = perform
        }
    }

    public static let defaultDuration = Duration.seconds(3)

    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    private let message: String
    private let id: AnyHashable
    private let visibleDuration: Duration
    private let action: Action?
    private let closeLabel: Text
    private let onDismiss: () -> Void

    /// - Parameters:
    ///   - message: Görünen ve duyurulan metin.
    ///   - id: Bildirimin kimliği; her yeni bildirimde yenidir.
    ///   - visibleDuration: Kendiliğinden kapanmadan önceki süre (VoiceOver kapalıyken).
    ///   - action: Metnin yanındaki eylem.
    ///   - closeLabel: VoiceOver açıkken görünen kapatma düğmesinin etiketi.
    ///   - onDismiss: Süre doldu veya kapatma düğmesine dokunuldu.
    public init(
        message: String,
        id: some Hashable,
        visibleDuration: Duration = Self.defaultDuration,
        action: Action? = nil,
        closeLabel: Text,
        onDismiss: @escaping () -> Void
    ) {
        self.message = message
        self.id = AnyHashable(id)
        self.visibleDuration = visibleDuration
        self.action = action
        self.closeLabel = closeLabel
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: Spacing.md) {
            Text(verbatim: message)
                .font(Typography.secondary)
                .multilineTextAlignment(action == nil && !isVoiceOverOn ? .center : .leading)
            if let action {
                Button(action: action.perform) {
                    action.title
                        .font(Typography.buttonSmall)
                        .frame(minHeight: Spacing.minTapTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(action.accessibilityIdentifier)
            }
            if isVoiceOverOn {
                Button(action: onDismiss) {
                    AppIcon.close
                        .font(Typography.buttonSmall)
                        .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(closeLabel)
            }
        }
        .foregroundStyle(Theme.onActionPrimary)
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, action == nil && !isVoiceOverOn ? Spacing.md : Spacing.xs)
        .background(Theme.actionPrimary, in: Capsule())
        .accessibilityElement(children: .contain)
        .task(id: id) {
            AccessibilityNotification.Announcement(message).post()
            guard !isVoiceOverOn else { return }
            try? await Task.sleep(for: visibleDuration)
            if !Task.isCancelled { onDismiss() }
        }
    }
}

#if DEBUG
#Preview("NoticeBanner") {
    VStack(spacing: Spacing.lg) {
        NoticeBanner(message: "Değişiklik kaydedilemedi", id: 1, closeLabel: Text(verbatim: "Kapat")) {}
        NoticeBanner(
            message: "ZES yerine Trugo · +4 dk · varış %19 → %22", id: 2,
            action: .init(Text(verbatim: "Geri al"), accessibilityIdentifier: "preview.undo") {},
            closeLabel: Text(verbatim: "Kapat")
        ) {}
    }
    .padding(Spacing.screenMargin)
}
#endif
