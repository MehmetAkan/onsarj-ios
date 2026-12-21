/// Yolculuğun durumu. Geçişler `JourneyAction` ile olur; tablo sözleşmedeki `POST /journeys/{id}/actions` ile aynıdır.
public enum JourneyState: Sendable, Hashable, CaseIterable {
    /// Oluşturuldu, navigasyon başlamadı.
    case created
    case navigating
    /// Şarj durağına varıldı, şarj başlamadı.
    case atCharger
    case charging
    case paused
    case completed
    case cancelled

    /// Tamamlandı ya da iptal edildi; başka eylem kabul etmez.
    public var isFinished: Bool {
        self == .completed || self == .cancelled
    }

    /// Eylem bu durumdan geçerli mi; geçerliyse varılan durum, değilse `nil`.
    public func applying(_ action: JourneyAction) -> JourneyState? {
        switch action.kind {
        case .complete: return isFinished || self == .created ? nil : .completed
        case .cancel: return isFinished ? nil : .cancelled
        case .pause: return Self.pausable.contains(self) ? .paused : nil
        default:
            guard let rule = Self.steps[action.kind], rule.from == self else { return nil }
            return rule.to
        }
    }

    /// Duraklatılabilen durumlar.
    private static let pausable: Set<JourneyState> = [.navigating, .atCharger, .charging]

    /// Tek kaynaklı geçişler: eylem → (kaynak, hedef).
    private static let steps: [JourneyAction.Kind: (from: JourneyState, to: JourneyState)] = [
        .start: (.created, .navigating),
        .arriveAtCharger: (.navigating, .atCharger),
        .startCharging: (.atCharger, .charging),
        .finishCharging: (.charging, .navigating),
        .skipCharger: (.atCharger, .navigating),
        .resume: (.paused, .navigating),
    ]
}
