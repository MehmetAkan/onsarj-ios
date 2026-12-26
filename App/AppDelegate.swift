import CarPlay
import UIKit

/// Uygulama temsilcisi (`OnsarjApp` içinde `@UIApplicationDelegateAdaptor`).
///
/// CarPlay sahneleri (araç ekranı ve gösterge paneli) burada tanımlanır, `Info.plist`'te değil: proje `Info.plist`'in
/// sahne bölümünü kendisi üretiyor
/// (`INFOPLIST_KEY_UIApplicationSceneManifest_Generation`) ve dosyaya yazılan sahne tanımı derlemede eziliyor.
/// `Info.plist`'te yalnızca panelin desteklendiğini söyleyen `CPSupportsDashboardNavigationScene` durur.
/// Telefon sahnesi SwiftUI'da kalır; ona ad verilmeyen yapılandırma döner, SwiftUI kendi sahne temsilcisini bağlar.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        switch connectingSceneSession.role {
        case .carTemplateApplication: configuration.delegateClass = CarPlaySceneDelegate.self
        case .CPTemplateApplicationDashboardSceneSessionRoleApplication:
            configuration.delegateClass = CarPlayDashboardSceneDelegate.self
        default: break
        }
        return configuration
    }
}
