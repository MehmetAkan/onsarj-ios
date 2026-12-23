import OnsarjDomain

/// Ana sayfanın alt sayfasındaki öğelerin dışarı verdiği sinyaller.
///
/// Hiçbiri ekran açmaz; geçişe `HomeMapView`'ın kapanışları üzerinden App katmanı karar verir
/// (CLAUDE.md 5.3 kural 1).
struct HomeSheetActions {
    /// Arama alanına dokunuldu.
    var search: () -> Void
    /// Arama alanının yanındaki "Kayıtlı planlar" butonuna dokunuldu.
    var savedPlans: () -> Void
    /// Kategori şeridinin başındaki "Ev" çipine dokunuldu.
    var home: (SavedPlace) -> Void
    /// Kategori şeridinde bir çipe dokunuldu.
    var category: (PlaceCategory) -> Void
    /// Araç kartındaki seçenekler simgesine dokunuldu.
    var options: () -> Void
    /// Araç kartında araç adına dokunuldu.
    var switchVehicle: () -> Void
    /// Araç yokken "Araç ekle"ye dokunuldu.
    var addVehicle: () -> Void
}
