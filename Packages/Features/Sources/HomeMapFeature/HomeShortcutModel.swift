import Foundation
import Observation
import OnsarjDomain

/// Kategori şeridinin başındaki "Ev" kısayolu: kullanıcının kayıtlı evi.
///
/// Kayıtlı yerler yalnızca hesaplı kullanıcıya açıktır (K-30); misafirde kısayol görünmez ve istek gönderilmez.
/// Yükleme hatası (ör. bağlantı yok) hata göstermez: son bilinen ev kalır, hiç yüklenmediyse kısayol görünmez.
@MainActor
@Observable
final class HomeShortcutModel {
    /// Yüklemeyi yeniden başlatan değerler: kayıtlı yerlerin sürümü ve kısayolun açık olup olmadığı (oturum).
    struct Trigger: Hashable {
        let revision: Int
        let isEnabled: Bool
    }

    /// Kayıtlı ev; yoksa, kısayol kapalıysa ya da hiç yüklenemediyse `nil`.
    private(set) var home: SavedPlace?

    @ObservationIgnored private let savedPlaces: (any SavedPlaces)?

    /// - Parameter savedPlaces: Kayıtlı yerlerin kaynağı; önizlemede `nil`.
    init(savedPlaces: (any SavedPlaces)?) {
        self.savedPlaces = savedPlaces
    }

    /// Evi yeniden yükler. Kısayol kapalıysa (misafir) ev kalkar; hata son bilinen evi korur.
    func load(isEnabled: Bool) async {
        guard isEnabled, let savedPlaces else {
            home = nil
            return
        }
        guard let places = try? await savedPlaces.savedPlaces() else { return }
        home = places.first { $0.kind == .home }
    }
}
