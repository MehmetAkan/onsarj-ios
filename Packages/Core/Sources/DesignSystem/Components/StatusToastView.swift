import SwiftUI

/// `StatusToast`'un kart görünümü: solda halkalı simge, ortada başlık ve isteğe bağlı açıklama, sağda isteğe bağlı
/// eylem ("Geri al", "Tekrar dene") ve kapatma düğmesi.
///
/// Kartın zemini soldan sağa türün tonundan (yeşil, turuncu ya da kırmızı) yarı saydam koyuya geçer; iki temada aynı
/// görünür. Metni VoiceOver'a duyurur ve `visibleDuration` sonra `onDismiss` ile kapanır; X'e dokunmak ya da kartı
/// yukarı kaydırmak da kapatır. **VoiceOver açıkken kendiliğinden kapanmaz:** kullanıcı bildirimi ve eylemini
/// bulabilsin diye X ile kapanır. Eyleme dokununca eylem çalışır; bildirimi kapatmak çağıranın işidir.
struct StatusToastView: View {
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    let toast: StatusToast
    let action: StatusToastAction?
    let visibleDuration: Duration
    let closeLabel: Text
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: Spacing.md) {
            icon
                .font(Typography.titleSmall)
                .foregroundStyle(iconColor)
                .accessibilityHidden(true)
            texts
            if let action {
                Button(action: action.perform) {
                    action.title
                        .font(Typography.buttonSmall)
                        .underline()
                        .foregroundStyle(Theme.onToast)
                        .frame(minHeight: Spacing.minTapTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(action.accessibilityIdentifier)
            }
            closeButton
        }
        .padding(.leading, Spacing.lg)
        .padding(.trailing, Spacing.xs)
        .padding(.vertical, Spacing.sm)
        .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget)
        .background(.ultraThinMaterial, in: shape)
        .background(gradient, in: shape)
        .overlay(shape.strokeBorder(Theme.toastBorder))
        .environment(\.colorScheme, .dark)
        .shadow(color: Theme.shadowFloating, radius: Spacing.md, y: Spacing.xs)
        .gesture(swipeUp)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("statusToast")
        .task(id: toast.id) {
            AccessibilityNotification.Announcement(toast.announcement).post()
            guard !isVoiceOverOn else { return }
            try? await Task.sleep(for: visibleDuration)
            if !Task.isCancelled { onDismiss() }
        }
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: toast.message)
                .font(Typography.bodyStrong)
                .foregroundStyle(Theme.onToast)
            if let detail = toast.detail {
                Text(verbatim: detail)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.onToastSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var closeButton: some View {
        Button(action: onDismiss) {
            AppIcon.close
                .font(Typography.body)
                .foregroundStyle(Theme.onToast)
                .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(closeLabel)
        .accessibilityIdentifier("statusToast.close")
    }

    /// Kartı yukarı fırlatmak kapatır; kısa ya da aşağı sürükleme bir şey yapmaz.
    private var swipeUp: some Gesture {
        DragGesture(minimumDistance: Spacing.md)
            .onEnded { value in
                if value.translation.height < -Spacing.lg { onDismiss() }
            }
    }

    /// Soldan sağa: türün tonundan koyu zemine.
    private var gradient: LinearGradient {
        let tint =
            switch toast.kind {
            case .error: Theme.toastErrorTint
            case .warning: Theme.toastWarningTint
            case .success: Theme.toastSuccessTint
            }
        return LinearGradient(colors: [tint, Theme.toastBackground], startPoint: .leading, endPoint: .trailing)
    }

    private var icon: AppIcon {
        switch toast.kind {
        case .error: .failure
        case .warning: .warning
        case .success: .success
        }
    }

    private var iconColor: Color {
        switch toast.kind {
        case .error: Theme.toastError
        case .warning: Theme.toastWarning
        case .success: Theme.toastSuccess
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
