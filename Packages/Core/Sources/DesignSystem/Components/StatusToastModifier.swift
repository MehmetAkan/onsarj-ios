import SwiftUI

extension View {
    /// Varsa bildirimi kart olarak gösterir; yukarıdan kayarak gelir, `visibleDuration` sonra `onDismiss` çağrılır
    /// ve çağıran bildirimi `nil` yapınca kayarak gider ("Hareketi Azalt" açıkken yalnızca solar).
    ///
    /// Ortamda `statusToastCenter` varsa (uygulamada her zaman) bildirim oraya iletilir ve açık sayfalardan bağımsız
    /// olarak ekranın en üstünde görünür; `placement` yalnızca bildirim noktası olmayan önizlemelerde kullanılır.
    ///
    /// Sayfanın üst çubuğunu kuran değiştiriciden (`safeAreaInset`) **sonra** uygulanır; böylece bildirim üst
    /// çubuğun hizasına oturur.
    ///
    /// ```swift
    /// content
    ///     .garagePage(title, onBack: onBack, onClose: onClose)
    ///     .statusToast(model.toast, placement: .modalHeader(leadingButton: true),
    ///                  closeLabel: Text("common.close", bundle: .onsarj), onDismiss: model.dismissToast)
    /// ```
    /// - Parameters:
    ///   - toast: Gösterilecek bildirim; `nil` ise bir şey görünmez.
    ///   - placement: Bildirimin yeri; sayfanın üst çubuğuna göre seçilir.
    ///   - action: Metnin yanındaki eylem.
    ///   - visibleDuration: Kendiliğinden kapanmadan önceki süre (VoiceOver kapalıyken).
    ///   - closeLabel: Kapatma düğmesinin (X) VoiceOver etiketi.
    ///   - onDismiss: Süre doldu veya kapatma düğmesine dokunuldu; çağıran bildirimi kaldırır.
    public func statusToast(
        _ toast: StatusToast?,
        placement: StatusToastPlacement,
        action: StatusToastAction? = nil,
        visibleDuration: Duration = StatusToast.defaultDuration,
        closeLabel: Text,
        onDismiss: @escaping () -> Void
    ) -> some View {
        modifier(
            StatusToastModifier(
                toast: toast, placement: placement, action: action, visibleDuration: visibleDuration,
                closeLabel: closeLabel, onDismiss: onDismiss))
    }
}

private struct StatusToastModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.statusToastCenter) private var center
    let toast: StatusToast?
    let placement: StatusToastPlacement
    let action: StatusToastAction?
    let visibleDuration: Duration
    let closeLabel: Text
    let onDismiss: () -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if let center {
            content.onChange(of: toast?.id, initial: true) { previous, current in
                forward(to: center, previous: previous, current: current)
            }
        } else {
            content.overlay(alignment: .top) { inline }
        }
    }

    /// Bildirim uygulamanın bildirim noktasına gider; gönderen kaldırdığı bildirimi oradan da geri çeker.
    private func forward(to center: StatusToastCenter, previous: StatusToast.ID?, current: StatusToast.ID?) {
        if let previous, previous != current { center.withdraw(previous) }
        guard let toast, toast.id == current else { return }
        center.show(
            StatusToastCenter.Entry(
                toast: toast, action: action, visibleDuration: visibleDuration, closeLabel: closeLabel,
                onDismiss: onDismiss))
    }

    /// Bildirim noktası olmayan yerde (önizlemeler) sayfanın üst çubuğuna göre yerinde çizim.
    private var inline: some View {
        ZStack {
            if let toast {
                StatusToastView(
                    toast: toast, action: action, visibleDuration: visibleDuration, closeLabel: closeLabel,
                    onDismiss: onDismiss
                )
                .id(toast.id)
                .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.leading, placement.leading)
        .padding(.trailing, placement.trailing)
        .padding(.top, placement.top)
        .animation(reduceMotion ? .easeInOut : .snappy, value: toast?.id)
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi: iPhone SE ve Pro Max × Large ve xxxLarge; ayrıca koyu tema.
struct StatusToastPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]

    static var previews: some View {
        Group {
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    samples
                        .dynamicTypeSize(typeSize)
                        .previewDevice(PreviewDevice(rawValue: device))
                        .previewDisplayName("\(device) · \(typeSize)")
                }
            }
            samples
                .preferredColorScheme(.dark)
                .previewDevice(PreviewDevice(rawValue: devices[1]))
                .previewDisplayName("\(devices[1]) · koyu")
        }
    }

    private static var samples: some View {
        VStack(spacing: Spacing.xl) {
            page(.error("Kod doğru değil. Kontrol edip tekrar dene."), backButton: true)
            page(.success("Plan kaydedildi", detail: "Kaydedilenler'de bulabilirsin."), backButton: true)
            page(.warning("Rotada yavaş şarj cihazı var", detail: "Şarj daha uzun sürebilir."), backButton: true)
            page(.error("Araç bilgisi yüklenemedi."), backButton: false, action: true)
        }
        .background(Theme.backgroundPrimary)
    }

    private static func page(_ toast: StatusToast, backButton: Bool, action: Bool = false) -> some View {
        Group {
            if backButton {
                ScreenHeader(LocalizedStringKey("Doğrulama kodu"), backLabel: "Geri", onBack: {})
            } else {
                ScreenHeader(LocalizedStringKey("Ayarlar"))
            }
        }
        .frame(maxWidth: .infinity, minHeight: Spacing.xxxl * 2, alignment: .top)
        .statusToast(
            toast,
            placement: .screenHeader(backButton: backButton),
            action: action
                ? StatusToastAction(Text(verbatim: "Tekrar dene"), accessibilityIdentifier: "preview") {}
                : nil,
            visibleDuration: .seconds(3600),
            closeLabel: Text(verbatim: "Kapat"),
            onDismiss: {}
        )
    }
}
#endif
