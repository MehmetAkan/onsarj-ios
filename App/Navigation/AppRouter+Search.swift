import OnsarjDomain

/// Ana sayfadan açılan aramanın yer türü seçimi: arama kapanır, yerler ana haritada pinle gösterilir (kategori
/// kartıyla aynı yol).
extension AppRouter {
    /// Aramada bir yer türüne dokunuldu.
    func searchCategorySelected(_ category: PlaceCategory) {
        isSearchPresented = false
        showPlacesOnMap(category)
    }
}
