import DesignSystem
import NavigationEngine
import SwiftUI

/// Sağ üstteki hız göstergesi: üstte aracın hızı, hemen altında ona hafifçe binerek yolun hız sınırı (km/sa).
///
/// Aracın hızı öndeki dairedir: sınırın altındayken yön kartıyla aynı yarı saydam, bulanık zemin ve kartın yazı
/// rengi; sınır aşılınca kırmızı zemin ve beyaz yazı. Sınır dairesi trafik levhası gibi beyaz zeminde koyu sayıdır.
/// Hız ölçülemiyorsa hız dairesi, sınır bilinmiyorsa sınır dairesi görünmez; sınır tahmin edilmez. Sayılar sabit
/// genişlikli rakamlarla yazılır, üç haneye geçince bir kademe küçülür. Daireler yazı boyutuyla büyür, bir üst sınırı
/// vardır.
struct SpeedIndicator: View {
    let speed: NavigationSpeed

    @ScaledMetric(relativeTo: .title) private var scaledDiameter = Spacing.xxxl + Spacing.sm

    var body: some View {
        VStack(spacing: speed.current != nil && speed.limit != nil ? -overlap : 0) {
            if let current = speed.current {
                currentSpeed(current)
                    .zIndex(1)
            }
            if let limit = speed.limit {
                limitSign(limit)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityIdentifier("navigation.speed")
    }

    /// Çap: 56 pt'den başlar, en çok 72 pt.
    private var diameter: CGFloat {
        min(scaledDiameter, Spacing.xxxl + Spacing.xl)
    }

    /// Hız dairesinin sınır dairesine bindiği pay; çapla birlikte büyür.
    private var overlap: CGFloat {
        diameter * Self.overlapRatio
    }

    private func currentSpeed(_ value: Int) -> some View {
        number(value)
            .foregroundStyle(speed.isOverLimit ? Theme.onSpeedOverLimit : Theme.textPrimary)
            .padding(Spacing.sm)
            .frame(width: diameter, height: diameter)
            .background {
                if speed.isOverLimit { Circle().fill(Theme.speedOverLimit) }
            }
            .floatingCard(shape: Circle())
    }

    private func limitSign(_ value: Int) -> some View {
        number(value)
            .foregroundStyle(Theme.onSpeedLimit)
            .padding(Spacing.sm)
            .frame(width: diameter, height: diameter)
            .background(Circle().fill(Theme.speedLimitSurface))
            .overlay(Circle().strokeBorder(Theme.borderSubtle))
            .overlay { shadowOfCurrentSpeed }
            .background { Circle().fill(Theme.shadowFloating).shadow(color: Theme.shadowFloating, radius: Spacing.sm) }
            .mask { cutOutBehindCurrentSpeed }
    }

    /// Hız dairesinin sınır dairesine düşen yumuşak gölgesi: iki açık daire üst üste gelince ayrılsın diye. Sınır
    /// dairesinin içine kırpılır; hız dairesinin altında kalan kısmı oyulduğu için yarı saydam zeminden görünmez.
    @ViewBuilder private var shadowOfCurrentSpeed: some View {
        if speed.current != nil {
            Circle()
                .fill(Theme.speedOverlapShadow)
                .frame(width: diameter, height: diameter)
                .offset(y: overlap - diameter + Spacing.sm)
                .blur(radius: Spacing.sm)
                .clipShape(Circle())
                .accessibilityHidden(true)
        }
    }

    /// Hız dairesi yarı saydam olduğundan, sınır dairesinin onun altında kalan payı oyulur; böylece bulanık zeminin
    /// arkasında beyaz bir şerit görünmez, hız dairesinin altında harita bulanır. Hız dairesi yoksa oyulacak yer yok.
    @ViewBuilder private var cutOutBehindCurrentSpeed: some View {
        let shadowRoom = Spacing.xxl
        Rectangle()
            .padding(-shadowRoom)
            .overlay(alignment: .top) {
                if speed.current != nil {
                    Circle()
                        .frame(width: diameter, height: diameter)
                        .offset(y: overlap - diameter)
                        .blendMode(.destinationOut)
                }
            }
            .compositingGroup()
    }

    private func number(_ value: Int) -> some View {
        Text(value, format: .number)
            .font(value >= Self.threeDigits ? Typography.numericLargeCompact : Typography.numericLarge)
            .lineLimit(1)
            .minimumScaleFactor(Self.minimumNumberScale)
    }

    /// Bu değerden itibaren sayı üç hanelidir ve küçük yazıyla yazılır.
    private static let threeDigits = 100

    /// Küçük yazı bile sığmazsa (en büyük yazı boyutu) sayı bu orana kadar küçülür; kesilmez.
    private static let minimumNumberScale: CGFloat = 0.6

    /// Hız dairesinin sınır dairesine binme payının çapa oranı.
    private static let overlapRatio: CGFloat = 0.14

    private var accessibilityText: Text {
        var parts: [String] = []
        if let current = speed.current { parts.append(NavigationText.format("navigation.speed.current", current)) }
        if let limit = speed.limit { parts.append(NavigationText.format("navigation.speed.limit", limit)) }
        if speed.isOverLimit { parts.append(NavigationText.localized("navigation.speed.overLimit")) }
        return Text(verbatim: parts.joined(separator: ", "))
    }
}
