import Localization
import OnsarjDomain
import SwiftUI

/// Arama sayfasının kipe ve hataya göre değişen metinleri.
extension SearchView {
    /// Seçim ve kayıt kiplerinin başlığı; göz atma kipinde başlık yok.
    static func titleKey(_ mode: SearchMode) -> LocalizedStringKey? {
        switch mode {
        case .browse: nil
        case .pick(.addStop, _): "routePlanning.addStop"
        case .pick(.chooseStart, _): "routePlanning.chooseStart"
        case .pick(.chooseStop, _): "routePlanning.chooseStop"
        case .pick(.chooseDestination, _): "routePlanning.chooseDestination"
        case .save(.home): "search.save.home"
        case .save(.work): "search.save.work"
        case .save(.other): "search.save.other"
        }
    }

    static func message(for error: SavedPlaceError) -> String {
        let key: String.LocalizationValue =
            switch error {
            case .listFull: "search.save.listFull"
            case .offline: "search.save.offline"
            default: "search.save.failed"
            }
        return String(localized: key, bundle: .onsarj)
    }
}
