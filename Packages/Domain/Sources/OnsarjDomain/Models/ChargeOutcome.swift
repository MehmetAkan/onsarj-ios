/// Sürücünün şarjdan sonra verdiği yanıt ("Cihaz sorunsuz çalıştı mı?", backend `charge-feedback`).
public enum ChargeOutcome: Sendable, Hashable {
    /// Cihaz sorunsuz çalıştı.
    case ok
    /// Sorun vardı; türü seçilmediyse backend `other` sayar.
    case problem(StationReportKind?)
}
