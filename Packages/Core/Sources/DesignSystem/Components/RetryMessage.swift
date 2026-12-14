import SwiftUI

/// Kısa hata metni ve altında "Tekrar dene" düğmesi; liste veya sayfa içeriğinin yerinde durur ("Ağlar yüklenemedi",
/// "Arama şu an kullanılamıyor"). Dış boşluk çağıranındır.
public struct RetryMessage: View {
    private let message: Text
    private let retryTitle: Text
    private let onRetry: () -> Void

    /// - Parameters:
    ///   - message: Ne olduğunu söyleyen metin.
    ///   - retryTitle: Düğmenin metni ("Tekrar dene").
    ///   - onRetry: Düğmeye dokunuldu.
    public init(_ message: Text, retryTitle: Text, onRetry: @escaping () -> Void) {
        self.message = message
        self.retryTitle = retryTitle
        self.onRetry = onRetry
    }

    public var body: some View {
        VStack(spacing: Spacing.md) {
            message
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            Button(action: onRetry) {
                retryTitle
                    .font(Typography.buttonSmall)
                    .foregroundStyle(Theme.onActionPrimary)
                    .padding(.horizontal, Spacing.lg)
                    .frame(minHeight: Spacing.minTapTarget)
                    .background(Theme.actionPrimary, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
    }
}
