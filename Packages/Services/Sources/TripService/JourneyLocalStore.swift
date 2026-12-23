import Foundation
import Networking
import OnsarjCore
import OnsarjDomain
import Storage

/// Yolculuğun cihazdaki kaydı (CLAUDE.md 5.5): bitmemiş son yolculuk (sunucu yanıtı biçiminde, `JourneyDTO`),
/// gönderilemeyen son konum, gönderilemeyen eylemlerin sırası ve konum sıra sayacı.
///
/// Veritabanı hatası navigasyonu durdurmaz: günlüğe yazılır, okuma `nil` döner.
actor JourneyLocalStore {
    private enum Kind {
        static let activeJourney = "journey.active"
        static let pendingCheckpoint = "journey.pendingCheckpoint"
        static let sequence = "journey.checkpointSequence"
        static let pendingActions = "journey.pendingActions"
    }

    private let database: LocalDatabase
    private let now: @Sendable () -> Date
    private let log = Log(.journeys)

    init(database: LocalDatabase, now: @escaping @Sendable () -> Date = Date.init) {
        self.database = database
        self.now = now
    }

    // MARK: - Etkin yolculuk

    /// Sunucudan gelen yolculuğu saklar; bittiyse yolculuğun bütün kayıtlarını siler.
    func remember(_ dto: JourneyDTO, journey: Journey) async {
        if journey.state.isFinished {
            await forget(journey.id)
            return
        }
        await save(dto, kind: Kind.activeJourney, id: journey.id.rawValue)
    }

    /// En son saklanan bitmemiş yolculuk.
    func activeJourney() async -> Journey? {
        do throws(LocalDatabaseError) {
            for document in try await database.documents(kind: Kind.activeJourney) {
                guard let dto = try? APIJSON.decoder().decode(JourneyDTO.self, from: document.payload),
                    let journey = JourneyMapper.journey(from: dto), !journey.state.isFinished
                else { continue }
                return journey
            }
        } catch {
            log.error("Yolculuk kaydı okunamadı: \(error.summary)")
        }
        return nil
    }

    // MARK: - Konum

    /// Konuma sıra numarası verir: son verilenden büyük ve en az şimdiki milisaniye. Uygulama yeniden kurulsa da
    /// sıra geriye gitmez (sunucu eski sıra numarasını yok sayar).
    func checkpoint(for position: JourneyPosition, of id: Journey.ID) async -> JourneyCheckpoint {
        let last = await number(kind: Kind.sequence, id: id.rawValue) ?? 0
        let sequence = max(last + 1, Int64((now().timeIntervalSince1970 * 1000).rounded(.down)))
        await save(sequence, kind: Kind.sequence, id: id.rawValue)
        return JourneyCheckpoint(sequence: sequence, position: position)
    }

    /// Gönderilemeyen son konum; öncekinin yerine geçer (sunucu yalnızca son konumu tutar).
    func keepPending(_ checkpoint: JourneyCheckpoint, for id: Journey.ID) async {
        await save(JourneyMapper.dto(from: checkpoint), kind: Kind.pendingCheckpoint, id: id.rawValue)
    }

    func pending(for id: Journey.ID) async -> JourneyCheckpoint? {
        guard let dto: CheckpointDTO = await value(kind: Kind.pendingCheckpoint, id: id.rawValue) else { return nil }
        return JourneyMapper.checkpoint(from: dto)
    }

    /// Gönderilen konum bekleyen konumsa (ya da ondan yeniyse) bekleyen kaydı siler.
    func clearPending(upTo sequence: Int64, for id: Journey.ID) async {
        guard let pending = await pending(for: id), pending.sequence <= sequence else { return }
        await delete(kind: Kind.pendingCheckpoint, id: id.rawValue)
    }

    // MARK: - Eylemler

    /// Gönderilemeyen eylemlerin sırası (istek gövdesi biçiminde, sürüm olmadan); boşsa kayıt silinir.
    func keepPendingActions(_ actions: [JourneyActionDTO], for id: Journey.ID) async {
        if actions.isEmpty {
            await delete(kind: Kind.pendingActions, id: id.rawValue)
        } else {
            await save(actions, kind: Kind.pendingActions, id: id.rawValue)
        }
    }

    func pendingActions(for id: Journey.ID) async -> [JourneyActionDTO] {
        await value(kind: Kind.pendingActions, id: id.rawValue) ?? []
    }

    // MARK: - Yardımcılar

    private func forget(_ id: Journey.ID) async {
        for kind in [Kind.activeJourney, Kind.pendingCheckpoint, Kind.sequence, Kind.pendingActions] {
            await delete(kind: kind, id: id.rawValue)
        }
    }

    private func number(kind: String, id: String) async -> Int64? {
        await value(kind: kind, id: id)
    }

    private func value<T: Decodable>(kind: String, id: String) async -> T? {
        do {
            guard let document = try await database.document(kind: kind, id: id) else { return nil }
            return try APIJSON.decoder().decode(T.self, from: document.payload)
        } catch let error as LocalDatabaseError {
            log.error("Yolculuk kaydı okunamadı: \(error.summary)")
        } catch {
            log.error("Yolculuk kaydı çözülemedi (\(kind))")
        }
        return nil
    }

    private func save(_ value: some Encodable, kind: String, id: String) async {
        do {
            let payload = try APIJSON.encoder().encode(value)
            try await database.save(LocalDatabase.Document(id: id, payload: payload, updatedAt: now()), kind: kind)
        } catch let error as LocalDatabaseError {
            log.error("Yolculuk kaydı yazılamadı: \(error.summary)")
        } catch {
            log.error("Yolculuk kaydı kodlanamadı (\(kind))")
        }
    }

    private func delete(kind: String, id: String) async {
        do throws(LocalDatabaseError) {
            try await database.deleteDocument(kind: kind, id: id)
        } catch {
            log.error("Yolculuk kaydı silinemedi: \(error.summary)")
        }
    }
}
