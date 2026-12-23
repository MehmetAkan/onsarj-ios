import SwiftUI

/// Kopyala düğmesi: dokununca metni panoya yazdırır ve hafif titreşim verir.
///
/// Panoya ne yazılacağını ve nasıl yazılacağını bileşen bilmez: `onCopy` kapanışıyla dışarıdan verilir. "Kopyalandı"
/// geri bildirimini düğmeyi içeren sayfa yeşil bildirimle (`StatusToast`) gösterir; düğme yerinde kalır. Düğme
/// görsel olarak bir simgedir; dokunma alanı `Spacing.minTapTarget` karesidir. Kullanım: istasyon detayındaki adres,
/// Ayarlar'daki hesap kimliği.
///
/// ```swift
/// CopyButton(Text("stationDetail.copyAddress", bundle: .onsarj)) {
///     pasteboard(detail.address)
///     toast = .success(String(localized: "stationDetail.addressCopied", bundle: .onsarj))
/// }
/// ```
public struct CopyButton: View {
    private let label: Text
    private let onCopy: () -> Void

    /// Her kopyalamada artar; titreşim bu değerin değişimine bağlıdır.
    @State private var copyCount = 0

    /// - Parameters:
    ///   - label: Düğmenin VoiceOver etiketi (ör. "Adresi kopyala").
    ///   - onCopy: Metni panoya yazar ve geri bildirimi gösterir.
    public init(_ label: Text, onCopy: @escaping () -> Void) {
        self.label = label
        self.onCopy = onCopy
    }

    public var body: some View {
        Button {
            onCopy()
            copyCount += 1
        } label: {
            AppIcon.copy
                .foregroundStyle(Theme.brandPrimary)
                .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .sensoryFeedback(.success, trigger: copyCount)
    }
}
