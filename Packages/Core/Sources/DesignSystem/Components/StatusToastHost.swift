import SwiftUI

/// `StatusToastCenter`'daki bildirimi ekranın en üstünde çizer; uygulama katmanı bunu açık sayfaların üstündeki
/// ayrı bir pencerede kurar.
///
/// Kart kenar boşluğundan kenar boşluğuna uzanır ve görünür kaldığı sürece üst köşelerdeki düğmeleri örter; kendi
/// kapatma düğmesi her zaman vardır. Yukarı kaydırınca da kapanır.
///
/// Bildirim yukarıdan kayarak gelir; gelince kısa bir ses (`StatusToastSound`) ve dokunsal geri bildirim verir
/// (başarı ya da hata titreşimi; uyarıda ses yok, hafif titreşim). Dokunuşlar yalnızca bildirimin kendisine gider
/// (`containsToast(at:)`).
public struct StatusToastHost: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let center: StatusToastCenter

    public init(center: StatusToastCenter) {
        self.center = center
    }

    /// Görünen bildirimin kimliği ve türü; her yeni bildirimde değişir, geri bildirimi tetikler.
    private struct Arrival: Equatable {
        let id: StatusToast.ID
        let kind: StatusToast.Kind
    }

    private var arrival: Arrival? {
        center.entry.map { Arrival(id: $0.toast.id, kind: $0.toast.kind) }
    }

    public var body: some View {
        ZStack {
            if let entry = center.entry {
                StatusToastView(
                    toast: entry.toast, action: entry.action, visibleDuration: entry.visibleDuration,
                    closeLabel: entry.closeLabel, onDismiss: center.dismiss
                )
                .id(entry.toast.id)
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    center.toastFrame = frame
                }
                .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.horizontal, StatusToastPlacement.top.leading)
        .padding(.top, StatusToastPlacement.top.top)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(reduceMotion ? .easeInOut : .spring(duration: 0.45, bounce: 0.2), value: center.entry?.toast.id)
        .onChange(of: arrival) { _, arrival in
            if let arrival { StatusToastSound.play(arrival.kind) }
        }
        .sensoryFeedback(trigger: arrival) { _, arrival in
            switch arrival?.kind {
            case .success: .success
            case .error: .error
            case .warning: .impact(weight: .light)
            case nil: nil
            }
        }
    }
}
