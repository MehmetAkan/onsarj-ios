import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Şarj sonrası kartta "Ne sorun vardı?" adımının sorun türleri: üç sütunlu ızgarada, üstte kırmızı simge, altında
/// kısa ad. Tek dokunuş türü seçer ve yanıtı gönderir. Beş tür iki satıra sığar; kart haritanın az kısmını kapatır.
///
/// Yazı büyüdükçe adlar alt satıra geçer ve karolar uzar; bir satırdaki karolar en uzununa eşitlenir.
struct ChargeProblemKindGrid: View {
    let kinds: [StationReportKind]
    let onKind: (StationReportKind) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.sm, alignment: .top), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: Spacing.sm) {
            ForEach(kinds, id: \.self) { kind in
                Button {
                    onKind(kind)
                } label: {
                    tile(kind)
                }
                .buttonStyle(KindTileStyle())
                .accessibilityIdentifier("navigation.chargeFeedback.kind.\(kind.rawValue)")
            }
        }
    }

    private func tile(_ kind: StationReportKind) -> some View {
        VStack(spacing: Spacing.xs) {
            kind.icon
                .font(Typography.titleSmall)
                .foregroundStyle(Theme.onDangerSubtle)
                .accessibilityHidden(true)
            Text(LocalizedStringKey("stationReport.kind." + kind.rawValue), bundle: .onsarj)
                .font(Typography.caption)
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget)
    }
}

private struct KindTileStyle: ButtonStyle {
    /// Basılı durumdaki saydamlık; `SecondaryButton` ile aynı.
    private static let pressedOpacity = 0.6

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.vertical, Spacing.md)
            .padding(.horizontal, Spacing.xs)
            .frame(maxHeight: .infinity)
            .background(Theme.backgroundCard, in: shape)
            .contentShape(shape)
            .opacity(configuration.isPressed ? Self.pressedOpacity : 1)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
    }
}

extension StationReportKind {
    /// Türün simgesi; şarj sonrası kartta türü adından önce tanıtır.
    fileprivate var icon: AppIcon {
        switch self {
        case .outOfService: .reportOutOfService
        case .accessProblem: .reportAccessProblem
        case .wrongInfo: .reportWrongInfo
        case .wrongLocation: .reportWrongLocation
        case .other: .reportOther
        }
    }
}
