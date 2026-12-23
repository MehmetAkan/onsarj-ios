/// Rotada kaçınılabilecek yol türleri.
public enum RouteAvoidance: Sendable, Equatable, Hashable, CaseIterable {
    /// Ücretli yollar ve köprüler.
    case tolls
    /// Otoyollar.
    case highways
    /// Feribotlar ve araba trenleri.
    case ferries
    /// Ülke sınırı geçişleri.
    case borders
    /// Toprak (asfaltsız) yollar. Sağlayıcıda en iyi çabadır: başka yol yoksa rota yine toprak yol içerebilir;
    /// arayüz bunu "en aza indir" diye anlatır, kesin kaçınma sözü vermez.
    case unpaved
}
