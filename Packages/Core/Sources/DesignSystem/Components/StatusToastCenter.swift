import CoreGraphics
import Observation
import SwiftUI

/// Uygulamanın tek bildirim noktası: ekranların `statusToast` değiştiricileri bildirimlerini buraya iletir,
/// `StatusToastHost` de onu açık sayfaların (modal, alt sayfa) **üstünde**, ekranın en üstünde çizer.
///
/// Böylece bildirim hangi sayfadan gelirse gelsin aynı yerde görünür ve modal kapansa da ekranda kalır. Aynı anda
/// tek bildirim görünür; yenisi eskisinin yerini alır. Uygulama katmanı bir örnek oluşturur, ortama
/// (`statusToastCenter`) koyar ve sunucuyu (`StatusToastHost`) sayfaların üstündeki ayrı bir pencerede kurar.
@MainActor
@Observable
public final class StatusToastCenter {
    /// Gösterilen bildirim ve onu ileten değiştiricinin seçenekleri.
    struct Entry {
        let toast: StatusToast
        let action: StatusToastAction?
        let visibleDuration: Duration
        let closeLabel: Text
        let onDismiss: () -> Void
    }

    private(set) var entry: Entry?

    /// Görünen bildirimin pencere koordinatlarındaki çerçevesi; dokunuşlar yalnızca bu alanda bildirime gider,
    /// geri kalanı alttaki sayfaya geçer.
    @ObservationIgnored var toastFrame: CGRect = .zero

    public init() {}

    /// Dokunuş bildirime mi düşüyor? Sunucu penceresi, alttaki sayfaya geçirilecek dokunuşları bununla ayırır.
    public func containsToast(at point: CGPoint) -> Bool {
        entry != nil && toastFrame.contains(point)
    }

    func show(_ entry: Entry) {
        self.entry = entry
    }

    /// Gönderen bildirimi kendisi kaldırdı; o bildirim hâlâ görünüyorsa kapanır. Yerini başka bir bildirim
    /// aldıysa ona dokunulmaz.
    func withdraw(_ id: StatusToast.ID) {
        if entry?.toast.id == id { entry = nil }
    }

    /// Süre doldu veya kapatma düğmesine dokunuldu: bildirim kalkar ve gönderen haberdar edilir.
    func dismiss() {
        let dismissed = entry
        entry = nil
        dismissed?.onDismiss()
    }
}

extension EnvironmentValues {
    /// Uygulamanın bildirim noktası. Doluyken `statusToast` bildirimi sayfanın içinde çizmez, buraya iletir;
    /// boşken (önizlemeler) sayfanın üst çubuğuna göre yerinde çizer.
    @Entry public var statusToastCenter: StatusToastCenter?
}
