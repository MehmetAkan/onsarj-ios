/// Bir SSE akışının nasıl izleneceği (`APIClient.events`).
///
/// Akış, uç olay gelene kadar izlenir. Sunucu akışı uç olaysız kapatırsa (ör. sözleşmedeki 2 dakika sınırı) ya da
/// bağlantı koparsa, son görülen `id` ile (`Last-Event-ID`) yeniden bağlanılır. Yeni olay getirmeyen ardışık
/// bağlantıların sayısı `maxReconnectAttempts`'i aşarsa izleme durur: son deneme ağ hatasıyla bittiyse o hata
/// fırlatılır, değilse akış uç olaysız biter ve çağıran durumu ayrıca sorar.
public struct EventStreamPolicy: Sendable {
    /// Bu olaydan sonra akış kapanır; sonra gelen olaylar yok sayılır.
    public let isTerminal: @Sendable (ServerSentEvent) -> Bool
    /// Yeni olay getirmeyen ardışık yeniden bağlanma denemelerinin en çoğu.
    public let maxReconnectAttempts: Int
    /// Yeniden bağlanmadan önceki bekleme.
    public let reconnectDelay: Duration

    public init(
        maxReconnectAttempts: Int = 3,
        reconnectDelay: Duration = .seconds(2),
        isTerminal: @escaping @Sendable (ServerSentEvent) -> Bool
    ) {
        self.isTerminal = isTerminal
        self.maxReconnectAttempts = maxReconnectAttempts
        self.reconnectDelay = reconnectDelay
    }
}
