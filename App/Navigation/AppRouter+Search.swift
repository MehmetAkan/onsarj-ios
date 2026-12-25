import OnsarjDomain

/// Ana sayfadan açılan aramanın yer türü seçimi: arama kapanır, ardından ana sayfadaki kategori çipiyle aynı
/// yakındaki yerler listesi açılır.
extension AppRouter {
    /// Arama alanına dokunuldu; yer türü araması bu noktanın çevresinde yapılır.
    func openSearch(near origin: GeoCoordinate) {
        searchOrigin = origin
        isSearchPresented = true
    }

    /// Aramada bir yer türüne dokunuldu.
    func searchCategorySelected(_ category: PlaceCategory) {
        pendingPlaces = category
        isSearchPresented = false
    }

    /// Arama kapandı; bekleyen yer türü varsa yakındaki yerler listesi açılır.
    func presentPendingPlaces() {
        guard let category = pendingPlaces, let origin = searchOrigin else { return }
        pendingPlaces = nil
        openPlaces(category, near: origin)
    }
}
