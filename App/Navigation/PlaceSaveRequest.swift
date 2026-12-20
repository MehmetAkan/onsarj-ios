import OnsarjDomain

/// "Kaydedilenler"den yer ekleme isteği: arama bu türde kayıt kipinde açılır (`SearchMode.save`).
struct PlaceSaveRequest: Identifiable, Equatable {
    let kind: SavedPlace.Kind

    var id: SavedPlace.Kind { kind }
}
