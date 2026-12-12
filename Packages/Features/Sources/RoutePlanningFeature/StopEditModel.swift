import Foundation
import Observation
import OnsarjDomain

/// "Durağı düzenle" sayfasının durumu: düzenlenen durak, alternatifler, yerel süzgeçler ve kart şeridinde seçili
/// kart.
///
/// Alternatifler sayfa açılınca bir kez istenir (`load`); hata halinde "Tekrar dene" yeniden ister. Süzgeçler
/// yereldir, istek atmaz; birden çok süzgeç birlikte uygulanır (hepsine uyan istasyonlar). Liste her zaman en küçük
/// süre farkından büyüğe sıralıdır.
///
/// **Kartlar:** ilk kart düzenlenen duraktır, ardından süzgeçlere uyan alternatifler; alternatif gösterilemiyorsa
/// (yükleniyor, hata, hiç yok, süzgeçle boş) tek bir açıklama kartı. Seçili kart harita ile kart şeridinin ortak
/// kaynağıdır: haritada bir işarete dokunmak da kartı seçer. Seçim yalnızca görünümü değiştirir, planı değiştirmez.
/// Seçili alternatif süzgeçten çıkarsa ilk kart seçilir.
@MainActor
@Observable
final class StopEditModel {
    enum State: Equatable {
        case loading
        case loaded([StopAlternative])
        case failed
    }

    /// Yerel süzgeç.
    enum Filter: CaseIterable, Hashable {
        case food
        case cafe
        case restroom
        /// En az `fastPowerKw`.
        case fast
        /// Yol yönünde (`RoadSide.sameSide`).
        case sameSide

        static let fastPowerKw: Double = 150

        func matches(_ alternative: StopAlternative) -> Bool {
            switch self {
            case .food: alternative.amenities.contains(.food)
            case .cafe: alternative.amenities.contains(.cafe)
            case .restroom: alternative.amenities.contains(.restroom)
            case .fast: alternative.maxPowerKw >= Self.fastPowerKw
            case .sameSide: alternative.roadSide == .sameSide
            }
        }
    }

    /// Kart şeridindeki bir kart.
    enum Card: Hashable {
        case current
        case alternative(Station.ID)
        /// Alternatif gösterilemiyor; neden `message`'da.
        case message
    }

    /// Açıklama kartının nedeni.
    enum Message: Equatable {
        case loading
        case failed
        case empty
        case filteredEmpty
    }

    /// Düzenlenen durağın plandaki sırası.
    let stopIndex: Int
    let stop: RoutePlanStop
    private(set) var state = State.loading
    private(set) var filters: Set<Filter> = []
    private(set) var selectedCard = Card.current

    @ObservationIgnored private let fetch: () async throws -> [StopAlternative]

    /// - Parameters:
    ///   - stopIndex: Durağın plandaki sırası.
    ///   - stop: Düzenlenen şarj durağı.
    ///   - fetch: Alternatiflerin kaynağı.
    init(stopIndex: Int, stop: RoutePlanStop, fetch: @escaping () async throws -> [StopAlternative]) {
        self.stopIndex = stopIndex
        self.stop = stop
        self.fetch = fetch
    }

    /// Süzgeçlere uyan alternatifler, en küçük süre farkından.
    var visibleAlternatives: [StopAlternative] {
        guard case .loaded(let alternatives) = state else { return [] }
        return alternatives.filter { alternative in filters.allSatisfy { $0.matches(alternative) } }
            .sorted { $0.tripDeltaMinutes < $1.tripDeltaMinutes }
    }

    /// Açıklama kartının nedeni; alternatif kartları varsa `nil`.
    var message: Message? {
        switch state {
        case .loading: .loading
        case .failed: .failed
        case .loaded(let all) where all.isEmpty: .empty
        case .loaded: visibleAlternatives.isEmpty ? .filteredEmpty : nil
        }
    }

    /// Şeritteki kartlar, soldan sağa.
    var cards: [Card] {
        [.current] + (message == nil ? visibleAlternatives.map { .alternative($0.id) } : [.message])
    }

    var selectedIndex: Int {
        cards.firstIndex(of: selectedCard) ?? 0
    }

    var selectedAlternative: StopAlternative? {
        guard case .alternative(let id) = selectedCard else { return nil }
        return visibleAlternatives.first { $0.id == id }
    }

    /// Seçili kartın istasyonu; açıklama kartında `nil`.
    var selectedStationID: Station.ID? {
        switch selectedCard {
        case .current: stop.station?.id
        case .alternative(let id): id
        case .message: nil
        }
    }

    /// Alternatifin kart ve harita numarası (1'den); süzgeç dışındaysa `nil`.
    func number(of alternative: StopAlternative) -> Int? {
        visibleAlternatives.firstIndex { $0.id == alternative.id }.map { $0 + 1 }
    }

    /// Kartı seçer (kaydırma veya sayfa göstergesi); şeritte olmayan kart yok sayılır.
    func select(_ card: Card) {
        guard cards.contains(card) else { return }
        selectedCard = card
    }

    /// Haritada dokunulan işaretin kartını seçer.
    func selectStation(_ id: Station.ID) {
        select(id == stop.station?.id ? .current : .alternative(id))
    }

    func isSelected(_ filter: Filter) -> Bool {
        filters.contains(filter)
    }

    func toggle(_ filter: Filter) {
        if filters.remove(filter) == nil {
            filters.insert(filter)
        }
        keepSelectionVisible()
    }

    func clearFilters() {
        filters.removeAll()
        keepSelectionVisible()
    }

    /// Seçili kart şeritten çıktıysa ilk kart seçilir.
    private func keepSelectionVisible() {
        if !cards.contains(selectedCard) {
            selectedCard = .current
        }
    }

    /// Alternatifleri ister; yalnızca yükleniyor veya hata halindeyken.
    func load() async {
        if case .loaded = state { return }
        state = .loading
        keepSelectionVisible()
        do {
            let alternatives = try await fetch()
            state = .loaded(alternatives)
        } catch is CancellationError {
            return
        } catch {
            state = .failed
        }
        keepSelectionVisible()
    }
}
