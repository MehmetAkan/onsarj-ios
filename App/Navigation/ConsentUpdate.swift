import Foundation
import OnsarjDomain

/// "Şartlar güncellendi" onayının sunumu: kullanıcının güncel sürümünü kabul etmediği zorunlu belgeler.
struct ConsentUpdate: Identifiable {
    let id = UUID()
    let documents: [LegalDocument]
}
