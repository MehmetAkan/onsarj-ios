import Foundation

/// CarPlay bazı geri çağrıları ve tamamlama bloklarını ana iş parçacığında değil, kendi XPC yanıt kuyruğunda çağırır
/// (2026-12-27 çökmesi). Ana aktöre bağlı bir blok orada Swift 6'nın çalışma zamanı denetimine takılır. Bu tip, bloğu
/// ana aktör dışında kurar ve işi ana aktöre taşır; hangi kuyruktan çağrılırsa çağrılsın iş ana iş parçacığında olur.
enum CarPlayCallbackHop {
    /// Ana iş parçacığından çağrılınca iş anında (eşzamanlı) yapılır; böylece CarPlay'in ana iş parçacığındaki
    /// çağrılarının sırası değişmez. Başka bir kuyruktan çağrılınca iş ana aktöre sıraya konur, çağıran beklemez.
    /// `assumeIsolated` yalnızca ana iş parçacığında olunduğu denetlendikten sonra çağrılır; bu yüzden çökmez.
    nonisolated static func run(_ work: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(work)
        } else {
            Task { @MainActor in work() }
        }
    }

    /// CarPlay'in `(Bool) -> Void` tamamlama blokları için: dönen blok ana aktöre bağlı değil, işi ana aktörde yapar.
    nonisolated static func completion(_ work: @escaping @MainActor () -> Void) -> (Bool) -> Void {
        { _ in run(work) }
    }
}
