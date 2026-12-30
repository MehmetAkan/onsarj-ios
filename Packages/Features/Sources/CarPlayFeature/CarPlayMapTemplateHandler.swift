import CarPlay
import CarPlayKit

/// Harita şablonunun bildirimleri: kaydırma kipi, yön düğmeleri ve aracın dokunmatik ekranındaki hareketler.
/// Dokunma hareketleri yalnızca haritayı kaydırmak ve yakınlaştırmak için kullanılır (Apple'ın kuralı). Eğim ve
/// döndürme hareketleri ana haritada kullanılmaz: harita kuzey yukarı ve düz bakar.
///
/// Navigasyonda: uygulama arka plandayken manevralar araçta bildirim olarak gösterilir; araç kendi navigasyonunu
/// başlatırsa (`mapTemplateDidCancelNavigation`) bizimki hemen bırakılır (Apple'ın kuralı). Durak uyarıları da
/// arka planda bildirim olarak çıkar.
@MainActor
final class CarPlayMapTemplateHandler: NSObject, CPMapTemplateDelegate, CPInterfaceControllerDelegate {
    private let screen: CarPlayMapScreen
    /// Kaydırma kipi açıldı (`true`) veya kapandı (`false`).
    var onPanningChanged: (Bool) -> Void = { _ in }
    /// Araç navigasyonu iptal etti (kendi navigasyonu başladı).
    var onNavigationCancelled: () -> Void = {}
    /// Durak uyarısı kapandı (süresi doldu, sürücü seçti ya da sistem kapattı).
    var onAlertDismissed: (CPNavigationAlert) -> Void = { _ in }
    /// Yolculuk önizlemesinde "Başlat"a basıldı; seçilen rota seçeneğiyle.
    var onTripStarted: (CPRouteChoice) -> Void = { _ in }
    /// Yolculuk önizlemesinde başka bir rota seçeneği seçildi (ilki gösterilirken de bildirilir).
    var onPreviewSelected: (CPRouteChoice) -> Void = { _ in }
    /// Bir şablon ekrandan kalktı (geri tuşu dahil).
    var onTemplateDisappeared: (CPTemplate) -> Void = { _ in }

    init(screen: CarPlayMapScreen) {
        self.screen = screen
    }

    func mapTemplateDidShowPanningInterface(_ mapTemplate: CPMapTemplate) {
        onPanningChanged(true)
    }

    func mapTemplateDidDismissPanningInterface(_ mapTemplate: CPMapTemplate) {
        onPanningChanged(false)
    }

    func mapTemplate(_ mapTemplate: CPMapTemplate, panWith direction: CPMapTemplate.PanDirection) {
        screen.pan(direction)
    }

    func mapTemplateDidBeginPanGesture(_ mapTemplate: CPMapTemplate) {
        screen.model.panGestureBegan()
    }

    func mapTemplate(
        _ mapTemplate: CPMapTemplate, didUpdatePanGestureWithTranslation translation: CGPoint, velocity: CGPoint
    ) {
        screen.model.panGestureChanged(translation: translation)
    }

    @available(iOS 26.0, *)
    func mapTemplateDidBeginZoomGesture(_ mapTemplate: CPMapTemplate) {
        screen.model.zoomGestureBegan()
    }

    @available(iOS 26.0, *)
    func mapTemplate(
        _ mapTemplate: CPMapTemplate,
        didUpdateZoomGestureWithCenter center: CGPoint,
        scale: CGFloat,
        velocity: CGFloat
    ) {
        screen.model.zoomGestureChanged(scale: scale)
    }

    /// Bu ve aşağıdaki iki geri çağrının kuyruğunu CarPlay belirtmez; iş ana aktöre taşınır (`CarPlayCallbackHop`).
    nonisolated func mapTemplateDidCancelNavigation(_ mapTemplate: CPMapTemplate) {
        CarPlayCallbackHop.run { [weak self] in self?.onNavigationCancelled() }
    }

    // MARK: - Arka plan bildirimleri
    //
    // CarPlay bu üç soruyu ana iş parçacığında sormaz: ör. `CPNavigationSession.upcomingManeuvers` atanınca yanıt,
    // CarPlay'in XPC yanıt kuyruğundan gelir. Sınıf `@MainActor` olduğundan yalıtılmış bir metot orada Swift 6'nın
    // çalışma zamanı denetimine takılıp uygulamayı durdurur (EXC_BREAKPOINT, 2026-12-27). Bu yüzden `nonisolated`
    // tutulur ve hiçbir duruma dokunmaz; yanıt her zaman sabittir.

    nonisolated func mapTemplate(_ mapTemplate: CPMapTemplate, shouldShowNotificationFor maneuver: CPManeuver) -> Bool {
        true
    }

    nonisolated func mapTemplate(
        _ mapTemplate: CPMapTemplate,
        shouldUpdateNotificationFor maneuver: CPManeuver,
        with travelEstimates: CPTravelEstimates
    ) -> Bool {
        true
    }

    nonisolated func mapTemplate(
        _ mapTemplate: CPMapTemplate, shouldShowNotificationFor navigationAlert: CPNavigationAlert
    ) -> Bool {
        true
    }

    nonisolated func mapTemplate(
        _ mapTemplate: CPMapTemplate,
        didDismiss navigationAlert: CPNavigationAlert,
        dismissalContext: CPNavigationAlert.DismissalContext
    ) {
        nonisolated(unsafe) let alert = navigationAlert
        CarPlayCallbackHop.run { [weak self] in self?.onAlertDismissed(alert) }
    }

    // MARK: - Araçtan başlatma

    nonisolated func mapTemplate(
        _ mapTemplate: CPMapTemplate, startedTrip trip: CPTrip, using routeChoice: CPRouteChoice
    ) {
        nonisolated(unsafe) let choice = routeChoice
        CarPlayCallbackHop.run { [weak self] in self?.onTripStarted(choice) }
    }

    /// CarPlay bunu hangi kuyrukta çağıracağını belirtmez; iş ana aktöre taşınır (`CarPlayCallbackHop`).
    nonisolated func mapTemplate(
        _ mapTemplate: CPMapTemplate, selectedPreviewFor trip: CPTrip, using routeChoice: CPRouteChoice
    ) {
        nonisolated(unsafe) let choice = routeChoice
        CarPlayCallbackHop.run { [weak self] in self?.onPreviewSelected(choice) }
    }

    /// CarPlay bunu hangi kuyrukta çağıracağını belirtmez; iş ana aktöre taşınır (`CarPlayCallbackHop`).
    nonisolated func templateDidDisappear(_ aTemplate: CPTemplate, animated: Bool) {
        nonisolated(unsafe) let template = aTemplate
        CarPlayCallbackHop.run { [weak self] in self?.onTemplateDisappeared(template) }
    }
}
