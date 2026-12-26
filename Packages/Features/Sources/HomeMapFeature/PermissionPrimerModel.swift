import LocationKit
import Observation
import PushNotifications

/// İzin açıklama ekranının durumu: sorulacak izinlerin sayfaları ve "Devam" ile sistem pencerelerinin sırası.
///
/// Ekran ana harita ilk açıldığında, sorulmamış izin varsa gösterilir (CLAUDE.md bölüm 7). Her izin kendi sayfasında
/// anlatılır; önce konum, sonra bildirim. Bir sayfadaki "Devam" yalnızca o sayfanın iznini ister ve sistem penceresi
/// kapanmadan sıradaki sayfaya geçilmez. Kullanıcının kararı ne olursa olsun son pencere kapanınca ekran biter. Daha
/// önce sorulmuş bir izin listede yer almaz, yeniden istenmez.
@MainActor
@Observable
final class PermissionPrimerModel {
    let items: [PermissionPrimerItem]
    /// Görünen sayfanın sırası.
    private(set) var index = 0
    /// Sistem penceresi açıkken "Devam" yeniden dokunulamaz.
    private(set) var isRequesting = false

    @ObservationIgnored private let locationSource: any LocationSource
    @ObservationIgnored private let notificationPermission: any NotificationPermission

    /// - Parameter items: Sorulacak izinler, isteneceği sırayla (`PermissionPrimerItem.pending`).
    init(
        items: [PermissionPrimerItem],
        locationSource: any LocationSource,
        notificationPermission: any NotificationPermission
    ) {
        self.items = items
        self.locationSource = locationSource
        self.notificationPermission = notificationPermission
    }

    /// Görünen sayfanın izni; liste boşsa ya da bittiyse `nil`.
    var current: PermissionPrimerItem? {
        items.indices.contains(index) ? items[index] : nil
    }

    /// "Devam": görünen sayfanın iznini ister, sistem penceresi kapanınca sıradaki sayfaya geçer.
    ///
    /// - Returns: Son sayfanın penceresi kapandıysa (ya da sorulacak izin yoksa) `true`; ekran kapanmalıdır.
    func continueTapped() async -> Bool {
        guard !isRequesting else { return false }
        guard let item = current else { return true }
        isRequesting = true
        defer { isRequesting = false }
        switch item {
        case .location:
            await requestLocation()
        case .notifications:
            _ = await notificationPermission.requestAuthorization()
        }
        guard items.indices.contains(index + 1) else { return true }
        index += 1
        return false
    }

    /// Konum iznini ister ve kullanıcı karar verene kadar bekler. İzin zaten belirlenmişse hemen döner.
    private func requestLocation() async {
        let updates = locationSource.authorizationUpdates()
        locationSource.requestAuthorization()
        for await authorization in updates where authorization != .notDetermined {
            return
        }
    }
}

/// Açıklama ekranında kendi sayfasında anlatılan ve sırayla istenen izin.
public enum PermissionPrimerItem: Sendable, Equatable, CaseIterable {
    case location
    case notifications

    /// Henüz sorulmamış izinler, isteneceği sırayla (önce konum). Boşsa ekran gösterilmez.
    @MainActor
    public static func pending(
        locationSource: any LocationSource,
        notificationPermission: any NotificationPermission
    ) async -> [PermissionPrimerItem] {
        var items: [PermissionPrimerItem] = []
        if locationSource.authorization == .notDetermined {
            items.append(.location)
        }
        if await notificationPermission.authorization() == .notDetermined {
            items.append(.notifications)
        }
        return items
    }
}
