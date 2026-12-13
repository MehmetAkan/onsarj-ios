/// Yakındaki istasyonlar listesinin sıralaması. Ham değer backend sözleşmesindeki dizgedir (`sort`).
public enum StationSort: String, Sendable, Hashable, CaseIterable {
    /// Yakından uzağa (varsayılan).
    case distance
    /// Güçlüden zayıfa.
    case power
    /// Boş ünitesi olanlar önce.
    case availability
}
