import SwiftUI

extension View {
    /// Varsa bildirimi sayfanın üstünde hap olarak gösterir; yukarıdan kayarak gelir, `visibleDuration` sonra
    /// `onDismiss` çağrılır ve çağıran bildirimi `nil` yapınca kayarak gider ("Hareketi Azalt" açıkken yalnızca
    /// solar).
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
    ///   - closeLabel: VoiceOver açıkken görünen kapatma düğmesinin etiketi.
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
    let toast: StatusToast?
    let placement: StatusToastPlacement
    let action: StatusToastAction?
    let visibleDuration: Duration
    let closeLabel: Text
    let onDismiss: () -> Void

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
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
            page(.success("Araç eklendi"), backButton: true)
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
