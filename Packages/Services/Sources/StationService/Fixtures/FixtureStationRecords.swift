// Debug fixture'ı (K-23): istasyon kayıtlarının kaynağı. Yalnızca Debug derlemesinde var.
#if DEBUG
import Foundation

/// Fixture backend'in istasyon kayıtları, sözleşmedeki `StationDetail` biçiminde. Varsayılan senaryoda elle yazılmış
/// JSON'lar (`FixtureStationPart1JSON`–`FixtureStationPart5JSON`), `dense` senaryosunda `DenseStationGenerator`.
enum FixtureStationRecords {
    static func records(for scenario: FixtureStationScenario) -> [StationDetailDTO] {
        switch scenario {
        case .default:
            // Gömülü JSON derleme zamanında sabittir; çözülemezse fixture'ın kendisi bozuktur.
            // swiftlint:disable:next force_try
            try! [part1, part2, part3, part4, part5]
                .flatMap { json in
                    try JSONDecoder().decode([StationDetailDTO].self, from: Data(json.utf8))
                }
        case .dense:
            DenseStationGenerator.records()
        }
    }
}
#endif
