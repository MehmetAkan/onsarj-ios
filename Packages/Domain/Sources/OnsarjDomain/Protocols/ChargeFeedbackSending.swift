/// Şarj sonucunun backend'e bildirilmesi (`POST /stations/{id}/charge-feedback`). Yalnızca hesaplı kullanıcıya
/// açıktır; istasyon yolculuğun şarj duraklarından biri olmalıdır. Yolculuk ve istasyon başına tek yanıt vardır:
/// yeniden göndermek öncekinin yerine geçer. Sürücü yanıt vermezse çağrılmaz.
public protocol ChargeFeedbackSending: Sendable {
    func send(_ outcome: ChargeOutcome, station: Station.ID, journey: Journey.ID) async throws
}
