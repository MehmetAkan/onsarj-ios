import SwiftUI

/// İstasyon özeti: hız şimşekleri ve güç, müsaitlik noktası ve soket oranı, en sağda olanak simgeleri. İstasyon
/// detayında, yakındaki istasyonlar listesinde ve plan durak listesinde aynı görünür.
///
/// Bileşen Domain tiplerini bilmez: metinleri, rengi ve simgeleri çağıran özellik verir. Parçaları
/// (`ChargingPowerLabel`, `AvailabilityLabel`, `AmenityIcons`) farklı yerleşimlerde tek başına da kullanılır.
public struct StationSummaryRow: View {
    private let power: ChargingPowerLabel?
    private let availability: AvailabilityLabel
    private let amenities: AmenityIcons

    public init(power: ChargingPowerLabel?, availability: AvailabilityLabel, amenities: AmenityIcons) {
        self.power = power
        self.availability = availability
        self.amenities = amenities
    }

    public var body: some View {
        HStack(spacing: Spacing.lg) {
            power
            availability
            Spacer(minLength: 0)
            amenities
        }
    }
}

/// Hız sınıfı şimşekleri (1–3) ve güç ("120 kW"). VoiceOver'da tek öğedir: hız sınıfı ve güç okunur.
public struct ChargingPowerLabel: View {
    private let boltCount: Int
    private let power: String
    private let speedLabel: String

    /// - Parameters:
    ///   - boltCount: Hız sınıfının şimşek sayısı.
    ///   - power: Biçimlenmiş güç ("120 kW").
    ///   - speedLabel: Hız sınıfının VoiceOver metni ("Hız: Çok hızlı").
    public init(boltCount: Int, power: String, speedLabel: String) {
        self.boltCount = boltCount
        self.power = power
        self.speedLabel = speedLabel
    }

    public var body: some View {
        HStack(spacing: Spacing.xs) {
            HStack(spacing: 0) {
                ForEach(0..<boltCount, id: \.self) { _ in AppIcon.charger }
            }
            .font(Typography.body)
            .foregroundStyle(Theme.availabilityAvailable)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(speedLabel)
            Text(verbatim: power)
                .font(Typography.numeric)
                .foregroundStyle(Theme.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Müsaitlik noktası ve soket oranı ("1/3" ya da canlı veri yoksa çağıranın metni).
public struct AvailabilityLabel: View {
    /// Noktanın çapı; yazı boyutuyla ölçeklenmez (haritadaki pindeki noktayla aynı).
    static let dotDiameter: CGFloat = 8

    private let color: Color
    private let text: String
    private let accessibilityText: String

    /// - Parameters:
    ///   - color: Müsaitlik rengi (`Theme.availability…`).
    ///   - text: Görünen oran.
    ///   - accessibilityText: VoiceOver metni ("3 soketin 1 tanesi müsait").
    public init(color: Color, text: String, accessibilityText: String) {
        self.color = color
        self.text = text
        self.accessibilityText = accessibilityText
    }

    public var body: some View {
        HStack(spacing: Spacing.xs) {
            Circle()
                .fill(color)
                .frame(width: Self.dotDiameter, height: Self.dotDiameter)
            Text(verbatim: text)
                .font(Typography.numeric)
                .foregroundStyle(Theme.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }
}

/// Olanak simgeleri, yan yana. Kartın özetidir; VoiceOver'da okunmaz (olanaklar detayda listelenir).
public struct AmenityIcons: View {
    private let icons: [AppIcon]

    public init(_ icons: [AppIcon]) {
        self.icons = icons
    }

    public var body: some View {
        HStack(spacing: Spacing.sm) {
            ForEach(icons, id: \.self) { $0 }
        }
        .font(Typography.body)
        .foregroundStyle(Theme.textPrimary)
        .accessibilityHidden(true)
    }
}
