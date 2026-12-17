/// Plan hesabının aşaması; plan beklenirken kullanıcıya adım adım gösterilir. Sıra her zaman bu sıradır, ama
/// bir aşama atlanabilir (ör. hesap kuyruğa girmeden başlarsa `queued` gelmez).
public enum RoutePlanStage: Int, Sendable, Equatable, Comparable, CaseIterable {
    /// Hesap sırada bekliyor.
    case queued
    /// Yol rotası hesaplanıyor.
    case routing
    /// Şarj durakları seçiliyor.
    case optimizing
    /// Plan doğrulanıyor.
    case verifying

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
