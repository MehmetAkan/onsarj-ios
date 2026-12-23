/// Navigasyon sürerken yolculuğun canlı hali (`GET /journeys/{id}/events`, olmazsa `GET /journeys/{id}` yoklaması).
/// Olaylar geçmiş değil güncel haldir; kaçırılan ara haller gelmez. Yolculuk bitince son hal verilir ve akış biter.
/// Bağlantı koparsa akış hata vermez: yoklamaya geçilir, bağlantı gelince akış yeniden denenir. Akışı tüketen görev
/// iptal edilince (ör. uygulama arka plana geçti) bağlantı kapanır.
public protocol JourneyLiveUpdating: Sendable {
    func updates(for id: Journey.ID) -> AsyncStream<JourneyUpdate>
}

/// Canlı akışın bir olayı.
public enum JourneyUpdate: Sendable, Hashable {
    /// Yolculuk değişti (durum, bekleyen plan, etkin plan).
    case journey(Journey)
    /// Kalan yolun tahmini; tahmin yapılamıyorsa (konum yok, rotadan uzak, durak atlanmış…) `nil`.
    case forecast(JourneyForecast?)
}
