import Observation
import SwiftUI

/// Kopyala düğmesi: dokununca metni panoya yazdırır, birkaç saniye "Kopyalandı" geri bildirimi gösterir ve hafif
/// titreşim verir; sonra kendiliğinden düğmeye döner.
///
/// Panoya ne yazılacağını ve nasıl yazılacağını bileşen bilmez: `onCopy` kapanışıyla dışarıdan verilir (testte
/// sahte bir pano). Geri bildirimin süresi ve titreşim bileşenin içindedir (`CopyFeedback`). Düğme görsel olarak
/// bir simgedir; dokunma alanı `Spacing.minTapTarget` karesidir. Kullanım: istasyon detayındaki adres, Ayarlar'daki
/// hesap kimliği.
///
/// ```swift
/// CopyButton(
///     Text("stationDetail.copyAddress", bundle: .onsarj),
///     copiedLabel: Text("stationDetail.addressCopied", bundle: .onsarj)
/// ) { pasteboard(detail.address) }
/// ```
public struct CopyButton: View {
    private let label: Text
    private let copiedLabel: Text
    private let onCopy: () -> Void

    @State private var feedback = CopyFeedback()

    /// - Parameters:
    ///   - label: Düğmenin VoiceOver etiketi (ör. "Adresi kopyala").
    ///   - copiedLabel: Kopyalandıktan sonra görünen metin (ör. "Kopyalandı").
    ///   - onCopy: Metni panoya yazar.
    public init(_ label: Text, copiedLabel: Text, onCopy: @escaping () -> Void) {
        self.label = label
        self.copiedLabel = copiedLabel
        self.onCopy = onCopy
    }

    public var body: some View {
        Group {
            if feedback.isShowing {
                Label {
                    copiedLabel
                } icon: {
                    AppIcon.checkmark
                }
                .font(Typography.caption)
                .foregroundStyle(Theme.availabilityAvailable)
                .transition(.opacity)
            } else {
                Button {
                    feedback.copy(onCopy)
                } label: {
                    AppIcon.copy
                        .foregroundStyle(Theme.brandPrimary)
                        .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(label)
            }
        }
        .animation(.default, value: feedback.isShowing)
        .sensoryFeedback(.success, trigger: feedback.count)
    }
}

/// Kopyalama geri bildiriminin durumu: kopyalanınca görünür, `duration` sonra kaybolur. Art arda kopyalamada süre
/// baştan başlar.
@MainActor
@Observable
final class CopyFeedback {
    /// Geri bildirimin görünme süresi.
    static let defaultDuration: Duration = .seconds(2)

    /// "Kopyalandı" görünüyor mu.
    private(set) var isShowing = false
    /// Her kopyalamada artar; titreşim bu değerin değişimine bağlıdır.
    private(set) var count = 0

    @ObservationIgnored private let duration: Duration
    @ObservationIgnored private var hideTask: Task<Void, Never>?

    init(duration: Duration = defaultDuration) {
        self.duration = duration
    }

    /// Metni yazdırır ve geri bildirimi başlatır.
    func copy(_ write: () -> Void) {
        write()
        count += 1
        isShowing = true
        hideTask?.cancel()
        hideTask = Task { [weak self, duration] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.isShowing = false
        }
    }
}
