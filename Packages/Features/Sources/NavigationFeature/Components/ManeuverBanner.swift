import DesignSystem
import NavigationEngine
import SwiftUI

/// Sol üstteki yön kartı: üst satırda dönüş oku ve manevraya kalan mesafe, altında girilecek yolun kısa adı
/// ("3150. Sok.", "D-400"). Talimat cümlesi yazılmaz; yolun adı ve numarası bilinmiyorsa kart yalnızca ok ve
/// mesafedir. Kart içeriği kadar geniştir ama azami genişliği vardır; uzun ad bu genişliğe kelime kelime kısalır.
/// VoiceOver tam talimatı okur.
///
/// Zemin bulanık, yarı saydam sistem malzemesidir (`.regularMaterial`) ve ince kenar çizgisi ile gölgeyle haritadan
/// ayrılır; malzeme her harita renginde metni okunur tutar ve "Saydamlığı Azalt" açıkken iOS onu kendiliğinden dolu
/// zemine çevirir. Yön oku zeminsiz, yazıyla aynı renktedir (koyu temada beyaz).
struct ManeuverBanner: View {
    let maneuver: NavigationManeuver

    var body: some View {
        HuggingWidthLayout(maxWidth: Self.maxWidth) {
            content
        }
        .foregroundStyle(Theme.textPrimary)
        .floatingCard(shape: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spokenLabel))
        .accessibilityIdentifier("navigation.maneuver")
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            instruction
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.md)
            if let note = maneuver.note {
                Divider()
                ManeuverNoteRow(note: note)
                    .padding(.horizontal, Spacing.lg)
                    .padding(.vertical, Spacing.sm)
            }
        }
    }

    private var instruction: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .center, spacing: Spacing.sm) {
                maneuver.kind.icon
                    .font(Typography.title)
                    .accessibilityHidden(true)
                Text(NavigationText.maneuverDistance(meters: maneuver.distanceMeters))
                    .font(Typography.numericLarge)
                    .lineLimit(1)
            }
            if let roadName = maneuver.roadName {
                RoadNameText(name: roadName)
            }
        }
    }

    /// Kartın azami genişliği 240 pt'dir; kart hız göstergesine doğru büyümez, en dar iPhone'da (SE, 375 pt) bile
    /// göstergeyle yan yana sığar. İçerik daha kısaysa kart içeriği kadar kalır.
    private static let maxWidth = Spacing.xxxl * 5

    /// VoiceOver'ın okuduğu metin: mesafe, SDK'nın tam talimatı (yoksa yolun adı) ve varsa ek bilgi.
    private var spokenLabel: String {
        let instruction = maneuver.text.isEmpty ? (maneuver.roadName ?? "") : maneuver.text
        let parts =
            [NavigationText.maneuverDistance(meters: maneuver.distanceMeters), instruction]
            + (maneuver.note.map { [ManeuverNoteRow.text(for: $0)] } ?? [])
        return parts.filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

/// Kartın altındaki ek bilgi satırı: simge ve kısa metin ("Dönel kavşakta 2. çıkış", "Hedef sağda", "Hemen
/// ardından" ve ikinci manevranın oku). Kartın azami genişliğine sığmazsa (büyük yazı boyutu) ikinci satıra geçer;
/// çıkış numarası gibi asıl bilgi kesilmez.
private struct ManeuverNoteRow: View {
    let note: NavigationManeuver.Note

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
            icon
                .font(Typography.bodyStrong)
                .accessibilityHidden(true)
            Text(verbatim: Self.text(for: note))
                .font(Typography.body)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var icon: AppIcon {
        switch note {
        case .roundaboutExit: NavigationManeuver.Kind.roundabout.icon
        case .arrivalSide: NavigationManeuver.Kind.arrive.icon
        case .then(let kind): kind.icon
        }
    }

    static func text(for note: NavigationManeuver.Note) -> String {
        switch note {
        case .roundaboutExit(let exit): NavigationText.format("navigation.maneuver.note.roundaboutExit", exit)
        case .arrivalSide(.left): NavigationText.localized("navigation.maneuver.note.arrivalLeft")
        case .arrivalSide(.right): NavigationText.localized("navigation.maneuver.note.arrivalRight")
        case .then: NavigationText.localized("navigation.maneuver.note.then")
        }
    }
}

/// İçeriği kadar geniş, ama en çok `maxWidth` (ya da önerilen genişlik) kadar olan kap. Yüksekliği bu genişlikte
/// içeriğin istediği kadardır; böylece daralınca ikinci satıra geçen metin kartın dışına taşmaz. `frame(maxWidth:)`
/// önerilen genişliği doldurur, `fixedSize` ise yüksekliği daralmadan önceki genişliğe göre ölçer; ikisi de bunu
/// sağlamaz.
private struct HuggingWidthLayout: Layout {
    let maxWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first else { return .zero }
        let width = width(for: content, proposal: proposal)
        return content.sizeThatFits(ProposedViewSize(width: width, height: nil))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?
            .place(
                at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(width: bounds.width, height: nil))
    }

    private func width(for content: LayoutSubview, proposal: ProposedViewSize) -> CGFloat {
        let limit = min(proposal.width ?? maxWidth, maxWidth)
        return min(content.sizeThatFits(.unspecified).width, limit)
    }
}

/// Yolun kısa adı tek satırdır ve kelime kelime kısalır: sığmayan sondaki kelimeler atılır ("Mustafa Kemal Atatürk
/// Bul." → "Mustafa Kemal Atatürk"), kelime ortadan bölünmez. Tek kelime bile sığmazsa sonundan "…" ile kesilir.
private struct RoadNameText: View {
    let name: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(prefixes, id: \.self) { prefix in
                line(prefix).fixedSize()
            }
            line(prefixes.last ?? name).truncationMode(.tail)
        }
    }

    /// Adın kelime önekleri, en uzundan en kısaya.
    private var prefixes: [String] {
        let words = name.split(separator: " ")
        return (1...max(words.count, 1)).reversed().map { words.prefix($0).joined(separator: " ") }
    }

    private func line(_ text: String) -> some View {
        Text(verbatim: text)
            .font(Typography.headline)
            .lineLimit(1)
    }
}

extension View {
    /// Haritanın üstünde yüzen kart görünümü: bulanık zemin, ince kenar ve yalnızca dışarı düşen gölge. Yön kartı ve
    /// hız dairesi aynı görünümü paylaşır.
    func floatingCard(shape: some InsettableShape) -> some View {
        background(.regularMaterial, in: shape)
            .overlay(shape.strokeBorder(Theme.borderSubtle))
            .background { OuterShadow(shape: shape) }
    }
}

/// Şeklin gölgesi; şeklin kapladığı alan maskeyle oyulur, böylece gölge yalnızca dışarıda görünür ve yarı saydam
/// zeminin içinden görünüp öğelere gölge vermiş gibi durmaz.
private struct OuterShadow<S: Shape>: View {
    let shape: S

    var body: some View {
        shape
            .fill(Theme.shadowFloating)
            .shadow(color: Theme.shadowFloating, radius: Spacing.md, y: Spacing.xs)
            .mask {
                Rectangle()
                    .padding(-Spacing.xxxl)
                    .overlay(shape.blendMode(.destinationOut))
                    .compositingGroup()
            }
            .accessibilityHidden(true)
    }
}
