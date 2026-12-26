import CarPlay
import Foundation
import Testing

@testable import Onsarj

/// CarPlay sahnelerinin temsilcileri derlenmiş `Info.plist`'ten bağlanır. SwiftUI uygulamasında kodla bağlamak işe
/// yaramaz; tanım eksik ya da yanlışsa uygulama araç ekranı açılırken çöker (TestFlight 1.0 (4)). Bu testler derleme
/// ayarı tanımı silerse ya da sınıf adı değişirse yakalar.
@Suite("CarPlay sahne yapılandırması")
struct CarPlaySceneConfigurationTests {
    @Test("Araç ekranı rolü CarPlaySceneDelegate'e bağlı")
    func carScene() throws {
        let delegate = try delegateClass(for: "CPTemplateApplicationSceneSessionRoleApplication")
        #expect(ObjectIdentifier(delegate) == ObjectIdentifier(CarPlaySceneDelegate.self))
        #expect(class_conformsToProtocol(delegate, CPTemplateApplicationSceneDelegate.self))
    }

    @Test("Gösterge paneli rolü CarPlayDashboardSceneDelegate'e bağlı")
    func dashboardScene() throws {
        let delegate = try delegateClass(for: "CPTemplateApplicationDashboardSceneSessionRoleApplication")
        #expect(ObjectIdentifier(delegate) == ObjectIdentifier(CarPlayDashboardSceneDelegate.self))
        #expect(class_conformsToProtocol(delegate, CPTemplateApplicationDashboardSceneDelegate.self))
    }

    /// Uygulamanın `Info.plist`'inde role bağlı ilk yapılandırmanın temsilci sınıfı.
    private func delegateClass(for role: String) throws -> AnyClass {
        let manifest = try #require(
            Bundle.main.object(forInfoDictionaryKey: "UIApplicationSceneManifest") as? [String: Any])
        let configurations = try #require(manifest["UISceneConfigurations"] as? [String: [[String: Any]]])
        let name = try #require(configurations[role]?.first?["UISceneDelegateClassName"] as? String)
        return try #require(NSClassFromString(name))
    }
}
