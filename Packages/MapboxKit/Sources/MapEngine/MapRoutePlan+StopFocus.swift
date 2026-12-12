import OnsarjDomain

extension MapRoutePlan {
    /// "Haritada plan" açıkken haritanın hali: seçili planın durakları kart kart gezilir. Diğer plan alternatifleri
    /// ve karşılaştırma balonları gizlenir; durak noktaları ve balonlar tam opak ve dokunmaya açık kalır. Seçili kart
    /// bir şarj durağıysa istasyonu "Durağı düzenle"deki düzenlenen durak işaretiyle, seçili (büyük) çizilir.
    public struct StopFocus: Equatable, Sendable {
        /// Seçili kartın şarj istasyonu; kart başlangıç, ara durak veya hedefse `nil`.
        public let selected: StopEdit.Marker?

        public init(selected: StopEdit.Marker?) {
            self.selected = selected
        }
    }
}
