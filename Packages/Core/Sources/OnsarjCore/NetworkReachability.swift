import Network

/// Cihazın internete çıkabildiğini bildirir (`NWPathMonitor`).
///
/// Sunucuya erişimi garanti etmez, yalnızca bir yolun (Wi-Fi, hücresel) açık olduğunu söyler; bağlantı yokken
/// ekranların "güncel değil" göstermesi için yeterlidir (CLAUDE.md 5.5).
public enum NetworkReachability {
    /// Bağlantı durumu: `true` bağlı, `false` bağlantı yok. İlk değer hemen, sonrakiler değiştikçe gelir. Akışı tüketen
    /// görev iptal edilince izleme durur.
    public static func updates() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { path in
                continuation.yield(path.status == .satisfied)
            }
            continuation.onTermination = { _ in monitor.cancel() }
            monitor.start(queue: DispatchQueue(label: "onsarj.networkReachability", qos: .utility))
        }
    }
}
