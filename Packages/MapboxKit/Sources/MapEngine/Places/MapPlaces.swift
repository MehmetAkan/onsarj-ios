/// Haritadaki yer türü aramasının sonuçları ve pine dokunma bildirimi. Pin ve ad etiketi stil katmanıyla çizilir
/// (`MapPlaceLayer`, CLAUDE.md 5.4); istasyon pinlerinin üstünde durur ve dokunuşta onlardan önce gelir.
public struct MapPlaces {
    /// Gösterilecek yerler; boşsa pin yoktur.
    public var places: [MapPlace]
    /// Bir pine ya da ad etiketine dokunulduğunda, yerin kimliğiyle.
    public var onPlaceTapped: (String) -> Void

    public init(places: [MapPlace] = [], onPlaceTapped: @escaping (String) -> Void = { _ in }) {
        self.places = places
        self.onPlaceTapped = onPlaceTapped
    }
}
