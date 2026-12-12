import MapEngine
import OnsarjDomain
import SwiftUI

/// Plan sonucunun üstündeki durak sayfaları: "Haritada plan" ve "Alternatif istasyonlar" (kodda "Durağı düzenle").
///
/// Sayfaların durumu (`planMap`, `stopEdit`) sayfa açılırken burada kurulur; harita da aynı durumdan beslenir.
/// İşaretler ve kamera odağı yalnızca sayfa yığının en üstündeyken gösterilir: "Haritada plan"ın üstüne
/// "Alternatif istasyonlar" itilince harita alternatiflere geçer, geri dönülünce seçili durağa döner.
extension DestinationsView {
    // MARK: - Sayfalar

    /// Seçili planın durakları, haritada kart kart.
    @ViewBuilder
    var planMapPage: some View {
        if let planMap {
            PlanMapPage(
                model: planMap,
                origin: draft.points.first,
                onFindAlternatives: { findAlternatives($0) },
                onAvoid: { index, permanently in
                    plan.avoid(stopAt: index, permanently: permanently, preferences: preferences)
                    returnToPlan()
                },
                onBack: pop,
                onClose: returnToPlan,
                onIdealHeightChange: { planMapHeight = $0 }
            )
        }
    }

    /// Seçili planın `index`'teki durağının alternatifleri; geri oku açıldığı sayfaya döner.
    @ViewBuilder
    func editStopPage(_ index: Int) -> some View {
        if let stopEdit, stopEdit.stopIndex == index {
            StopEditPage(
                model: stopEdit,
                onReplace: { alternative in
                    plan.replace(stopAt: index, with: alternative)
                    returnToPlan()
                },
                onAvoid: { permanently in
                    plan.avoid(stopAt: index, permanently: permanently, preferences: preferences)
                    returnToPlan()
                },
                onBack: pop,
                onClose: returnToPlan,
                onIdealHeightChange: { editHeight = $0 }
            )
        }
    }

    // MARK: - Açma

    /// "Haritada plan" plan sonucunun üstüne itilir, `stopIndex`'teki durak seçili; başka bir sayfa açıksa onun
    /// yerine geçer.
    func showPlanMap(at stopIndex: Int) {
        guard let index = path.firstIndex(of: .planResult), let selected = plan.selectedPlan else { return }
        planMap = PlanMapModel(plan: selected, startingAt: stopIndex)
        path = Array(path.prefix(through: index)) + [.planMap]
    }

    /// Haritada uzun basılan şarj durağı. "Haritada plan" zaten en üstteyse yalnızca kart seçilir; durak seçili planda
    /// değilse bir şey yapılmaz.
    func showPlanMap(of station: Station) {
        if let viewingPlanMap {
            viewingPlanMap.selectStation(station.id)
            return
        }
        guard let index = plan.selectedPlan?.stops.firstIndex(where: { $0.station?.id == station.id }) else { return }
        showPlanMap(at: index)
    }

    /// "Alternatif istasyonlar" itilir: "Haritada plan" en üstteyse onun üstüne (geri oku oraya döner), değilse plan
    /// sonucunun üstüne.
    func findAlternatives(_ stopIndex: Int) {
        let base: Destination = path.last == .planMap ? .planMap : .planResult
        guard let index = path.firstIndex(of: base), let stops = plan.selectedPlan?.stops,
            stops.indices.contains(stopIndex)
        else { return }
        stopEdit = StopEditModel(stopIndex: stopIndex, stop: stops[stopIndex]) { [plan] in
            try await plan.alternatives(forStopAt: stopIndex)
        }
        path = Array(path.prefix(through: index)) + [.editStop(stopIndex)]
    }

    // MARK: - Harita

    /// "Durağı düzenle" en üstteyken durumu; harita işaretleri ve odak yalnızca o zaman gösterilir.
    var editingStop: StopEditModel? {
        guard case .editStop = path.last else { return nil }
        return stopEdit
    }

    /// "Haritada plan" en üstteyken durumu.
    var viewingPlanMap: PlanMapModel? {
        guard path.last == .planMap else { return nil }
        return planMap
    }

    /// Haritada şarj durağına dokunuldu: "Haritada plan" açıkken kartı seçilir, değilse istasyon detayı itilir.
    func chargeStopTapped(_ station: Station) {
        if let viewingPlanMap {
            select { viewingPlanMap.selectStation(station.id) }
        } else {
            showStation(station)
        }
    }

    /// Haritada bir durak sayfası işaretine dokunuldu: kart şeridi o karta kayar.
    func selectStopMarker(_ id: Station.ID) {
        if let editingStop {
            select { editingStop.selectStation(id) }
        } else if let viewingPlanMap {
            select { viewingPlanMap.selectStation(id) }
        }
    }

    private func select(_ change: () -> Void) {
        withAnimation(reduceMotion ? nil : .snappy, change)
    }

    // MARK: - Kademe

    /// "Durağı düzenle"nin içerik yüksekliği.
    var editDetent: PresentationDetent {
        editHeight.map { .height($0) } ?? .medium
    }

    /// "Haritada plan"ın içerik yüksekliği.
    var planMapDetent: PresentationDetent {
        planMapHeight.map { .height($0) } ?? .medium
    }
}

extension DestinationsView.Destination {
    var isEditStop: Bool {
        if case .editStop = self { return true }
        return false
    }
}
