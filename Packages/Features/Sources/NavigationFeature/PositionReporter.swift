import Foundation
import OnsarjCore
import OnsarjDomain

/// Navigasyon sürerken konumu yolculuğa bildirir (`POST /journeys/{id}/checkpoints`) ve bekleyen yolculuk
/// eylemlerini yeniden dener.
///
/// - Her `interval`'da bir tur atılır; konum son bildirilenle aynıysa (araç duruyor, ör. şarjda) bildirilmez.
/// - Bağlantı yoksa depo son konumu cihazda saklar ve sonraki bildirim onun yerine geçer (CLAUDE.md 5.5); tur
///   bekleyen eylemleri de gönderir, böylece bağlantı geri gelince sıra en geç bir tur içinde boşalır.
/// - Batarya turda bildirilmez: araçtan canlı batarya verisi alınmıyor. Sürücü bataryayı girerse (`reportBattery`)
///   o konum ölçülmüş seviyeyle bir kez bildirilir; sunucunun tahmini ona dayanır.
@MainActor
final class PositionReporter {
    /// Sözleşmedeki önerilen bildirim aralığı (Docs/Backend/journeys.md).
    static let defaultInterval: Duration = .seconds(12)

    private let journeyID: Journey.ID
    private let repository: any JourneyRepository
    private let sync: JourneySync
    private let interval: Duration
    private var lastReported: GeoCoordinate?
    private var loop: Task<Void, Never>?
    private let log = Log(.journeys)

    init(
        journeyID: Journey.ID,
        repository: any JourneyRepository,
        sync: JourneySync,
        interval: Duration = PositionReporter.defaultInterval
    ) {
        self.journeyID = journeyID
        self.repository = repository
        self.sync = sync
        self.interval = interval
    }

    /// Turları başlatır; önceki döngü varsa durdurulur.
    /// - Parameters:
    ///   - location: Güncel konum; bilinmiyorsa `nil`.
    ///   - onLocation: Her turda bilinen konumla çağrılır (ör. duraktan ayrılmanın denetimi).
    func start(
        location: @escaping @MainActor () -> GeoCoordinate?,
        onLocation: @escaping @MainActor (GeoCoordinate) async -> Void = { _ in }
    ) {
        loop?.cancel()
        let interval = interval
        loop = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: interval)
                guard !Task.isCancelled, let self else { return }
                let current = location()
                await self.tick(location: current)
                if let current { await onLocation(current) }
            }
        }
    }

    func stop() {
        loop?.cancel()
        loop = nil
    }

    /// Bir tur: bekleyen eylemleri gönderir, konum değiştiyse bildirir.
    func tick(location: GeoCoordinate?) async {
        await sync.resend()
        guard let location, location != lastReported else { return }
        await report(location, battery: nil)
    }

    /// Sürücünün girdiği bataryayı konumla bildirir (sunucuda ölçülmüş seviye olur).
    func reportBattery(_ battery: BatteryLevel, at location: GeoCoordinate) async {
        await report(location, battery: battery)
    }

    private func report(_ location: GeoCoordinate, battery: BatteryLevel?) async {
        let position = JourneyPosition(
            coordinate: location, horizontalAccuracyMeters: nil, battery: battery, recordedAt: .now)
        do {
            try await repository.report(position, for: journeyID)
            lastReported = location
        } catch {
            log.notice("Konum bildirilemedi: \(error)")
        }
    }
}
