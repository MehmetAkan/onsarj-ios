/// Navigasyon bitince araçta Planlar listesinin açılıp açılmayacağı. Liste yalnızca sürücünün yolculuğu bitirdiği
/// durumlarda bir kez açılır: hedefe varıldığında ve sürücü "Bitir"i onayladığında (araçta ya da telefonda). Rotası
/// alınamayan, yeni rota için kapanan ya da aracın kendi navigasyonuyla iptal edilen yolculukta açılmaz; CarPlay
/// bağlantısı koparsa araç arayüzü zaten kapanır.
struct CarPlayPlansAfterNavigation {
    /// Sürücü "Bitir"i onayladı; yolculuğun araçta kapanması bekleniyor.
    private(set) var endRequested = false

    /// Sürücü "Bitir"i onayladı (araçta ya da telefonda).
    mutating func driverEnded() {
        endRequested = true
    }

    /// Araç kendi navigasyonunu başlattı; bekleyen "Bitir" sayılmaz.
    mutating func carCancelledNavigation() {
        endRequested = false
    }

    /// Araçta yeni yolculuk açıldı; önceki yolculuktan kalan "Bitir" (ör. varıştan sonra onaylanan) sayılmaz.
    mutating func navigationStarted() {
        endRequested = false
    }

    /// Araçtaki yolculuk kapandı; `state` kapanıştaki durum. Liste açılacaksa `true`; bekleyen "Bitir" bir kez
    /// kullanılır.
    mutating func navigationDidEnd(in state: CarPlayGuidanceState) -> Bool {
        defer { endRequested = false }
        return state == .arrived || endRequested
    }
}
