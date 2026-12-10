/// Noktalar arasındaki ön rotalar: birincil (önerilen) rota ve en çok `maximumAlternatives` alternatif. Kullanıcı
/// Hedefler haritasında birini seçebilir; seçim plana aktarılmaz, plan yine noktalarla istenir.
///
/// Alternatif her istekte gelmez (kaynak bulamayabilir); yoksa yalnızca birincil rota vardır, bu bir hata değildir.
public struct RouteEstimateSet: Sendable, Hashable {
    /// Alternatif rotaların en büyük sayısı (Mapbox Directions en çok iki alternatif verir).
    public static let maximumAlternatives = 2

    public let primary: RouteEstimate
    /// Birincil dışındaki rotalar, kaynağın önerisi sırasıyla. Fazlası atılır.
    public let alternatives: [RouteEstimate]

    public init(primary: RouteEstimate, alternatives: [RouteEstimate] = []) {
        self.primary = primary
        self.alternatives = Array(alternatives.prefix(Self.maximumAlternatives))
    }

    /// Tüm rotalar: önce birincil, sonra alternatifler.
    public var routes: [RouteEstimate] {
        [primary] + alternatives
    }
}
