import SafariServices
import SwiftUI

/// Web sayfasını uygulamanın içinde, Safari görünümüyle açar (`SFSafariViewController`).
///
/// Kullanıcı Ayarlar'dan çıkmadan sayfayı okur ve "Bitti" ile döner; tarayıcının çerezleri ve parola doldurma
/// özellikleri kullanılabilir, uygulama sayfanın içeriğini görmez.
struct SafariView: UIViewControllerRepresentable {
    let url: URL
    let onFinish: () -> Void

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.delegate = context.coordinator
        controller.dismissButtonStyle = .done
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {
        context.coordinator.onFinish = onFinish
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    final class Coordinator: NSObject, SFSafariViewControllerDelegate {
        var onFinish: () -> Void

        init(onFinish: @escaping () -> Void) {
            self.onFinish = onFinish
        }

        func safariViewControllerDidFinish(_ controller: SFSafariViewController) {
            onFinish()
        }
    }
}

extension View {
    /// Bu görünümün altındaki `openURL` çağrılarından web adreslerini (`http`, `https`) uygulama içinde Safari
    /// görünümüyle açar; diğerleri (ör. iOS Ayarlar) sistemin varsayılanıyla açılır.
    func opensWebLinksInApp() -> some View {
        modifier(InAppWebLinks())
    }
}

private struct InAppWebLinks: ViewModifier {
    @State private var presented: PresentedURL?

    func body(content: Content) -> some View {
        content
            .environment(
                \.openURL,
                OpenURLAction { url in
                    guard ["http", "https"].contains(url.scheme?.lowercased()) else { return .systemAction }
                    presented = PresentedURL(url: url)
                    return .handled
                }
            )
            .fullScreenCover(item: $presented) { item in
                SafariView(url: item.url) { presented = nil }
                    .ignoresSafeArea()
            }
    }
}

private struct PresentedURL: Identifiable {
    let url: URL
    var id: URL { url }
}
