import SwiftUI

/// `StatusToast`'un hap görünümü: simge, metin, isteğe bağlı eylem ("Geri al", "Tekrar dene") ve VoiceOver açıkken
/// kapatma düğmesi.
///
/// Metni VoiceOver'a duyurur ve `visibleDuration` sonra `onDismiss` ile kapanır. **VoiceOver açıkken kendiliğinden
/// kapanmaz:** kullanıcı bildirimi ve eylemini bulabilsin diye kapatma düğmesi görünür, bildirim onunla kapanır.
/// Eyleme dokununca eylem çalışır; bildirimi kapatmak çağıranın işidir. Metin uzunsa satır kırılır; hap
/// yükseldikçe kapsül biçimi korunur.
struct StatusToastView: View {
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    let toast: StatusToast
    let action: StatusToastAction?
    let visibleDuration: Duration
    let closeLabel: Text
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: Spacing.sm) {
            icon
                .font(Typography.buttonSmall)
                .accessibilityHidden(true)
            Text(verbatim: toast.message)
                .font(Typography.buttonSmall)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            if let action {
                Button(action: action.perform) {
                    action.title
                        .font(Typography.buttonSmall)
                        .underline()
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
        .foregroundStyle(Theme.onFeedback)
        .padding(.leading, Spacing.lg)
        .padding(.trailing, action == nil && !isVoiceOverOn ? Spacing.lg : Spacing.sm)
        .padding(.vertical, Spacing.xs)
        .frame(minHeight: Spacing.minTapTarget)
        .background(background, in: Capsule())
        .shadow(color: Theme.shadowFloating, radius: Spacing.sm, y: Spacing.xs)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("statusToast")
        .task(id: toast.id) {
            AccessibilityNotification.Announcement(toast.message).post()
            guard !isVoiceOverOn else { return }
            try? await Task.sleep(for: visibleDuration)
            if !Task.isCancelled { onDismiss() }
        }
    }

    private var icon: AppIcon {
        switch toast.kind {
        case .error: .failure
        case .success: .success
        }
    }

    private var background: Color {
        switch toast.kind {
        case .error: Theme.feedbackError
        case .success: Theme.feedbackSuccess
        }
    }
}

/// Bildirimin eylemi ("Geri al", "Tekrar dene").
public struct StatusToastAction {
    let title: Text
    let accessibilityIdentifier: String
    let perform: () -> Void

    public init(_ title: Text, accessibilityIdentifier: String, perform: @escaping () -> Void) {
        self.title = title
        self.accessibilityIdentifier = accessibilityIdentifier
        self.perform = perform
    }
}
