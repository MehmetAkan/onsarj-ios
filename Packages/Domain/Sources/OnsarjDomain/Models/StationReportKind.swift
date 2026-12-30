/// İstasyon sorun bildiriminin türü (backend `StationReportKind`). Yeni değer eklenebilir; tanınmayan değer eşlemede
/// atlanır.
public enum StationReportKind: String, Sendable, Hashable, CaseIterable {
    /// Cihaz çalışmıyor ya da arızalı.
    case outOfService = "out_of_service"
    /// İstasyonun konumu yanlış.
    case wrongLocation = "wrong_location"
    /// İstasyona erişilemiyor (kapalı alan, giriş yok).
    case accessProblem = "access_problem"
    /// Bilgiler yanlış (soket, güç, işletmeci).
    case wrongInfo = "wrong_info"
    /// Diğer.
    case other
}
