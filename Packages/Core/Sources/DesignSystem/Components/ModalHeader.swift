import SwiftUI

/// Yığınlı modalların üst çubuğu: ortada başlık, solda isteğe bağlı geri oku veya yuvarlak bir eylem düğmesi,
/// sağda yuvarlak X ya da (X'i olmayan modallarda) yuvarlak bir eylem düğmesi (`CircleAction`).
///
/// Sistem gezinme çubuğu yerine kullanılır; düğmeler iOS sürümünden bağımsız olarak aynı görünür
/// (plan seçenekleri, araç ayarları). X modalın tamamını kapatır. Başlık her zaman ortadadır: iki
/// yanda geniş olan tarafın genişliği kadar boşluk bırakır. Ekran sistem çubuğunu
/// `.hidesNavigationBar()` ile gizler; kenardan kaydırarak geri dönme açık kalır.
///
/// ```swift
/// ModalHeader(Text("plan.title", bundle: .onsarj),
///             backLabel: Text("common.back", bundle: .onsarj), onBack: pop,
///             closeLabel: Text("common.close", bundle: .onsarj), onClose: close)
/// ```
public struct ModalHeader: View {
    /// X ile aynı görünen yuvarlak eylem düğmesi. Solda (ör. ek filtreler; geri okuyla birlikte verilmez, yığının
    /// kök sayfasında kullanılır) veya sağda, X'in yerinde (ör. Hedefler'de plan seçenekleri) durur.
    public struct CircleAction {
        let icon: AppIcon
        let label: Text
        let showsIndicator: Bool
        let isEnabled: Bool
        let action: () -> Void

        /// - Parameters:
        ///   - icon: Düğmenin simgesi.
        ///   - label: VoiceOver etiketi.
        ///   - showsIndicator: Sağ üstte küçük nokta (ör. bir filtre açık). VoiceOver'a ayrıca bildirilmez;
        ///     durumu etiket veya değer anlatır.
        ///   - isEnabled: `false` ise düğme soluk çizilir ve dokunuşa tepki vermez (ör. değişiklik yokken "Kaydet").
        ///   - action: Dokunulduğunda.
        public init(
            icon: AppIcon,
            label: Text,
            showsIndicator: Bool = false,
            isEnabled: Bool = true,
            action: @escaping () -> Void
        ) {
            self.icon = icon
            self.label = label
            self.showsIndicator = showsIndicator
            self.isEnabled = isEnabled
            self.action = action
        }
    }

    /// Nokta işaretinin çapı; yazı boyutuyla ölçeklenmez.
    private static let indicatorDiameter: CGFloat = 8

    private let title: Text
    private let backLabel: Text?
    private let onBack: (() -> Void)?
    private let leadingAction: CircleAction?
    private let trailing: Trailing

    /// Sağdaki düğme.
    private enum Trailing {
        case close(label: Text, action: () -> Void)
        case action(CircleAction)
    }

    @State private var sideWidth: CGFloat = Spacing.minTapTarget

    /// - Parameters:
    ///   - title: Başlık.
    ///   - backLabel: Geri okunun VoiceOver etiketi; `onBack` verilmezse kullanılmaz.
    ///   - onBack: Geri okuna dokunuldu; `nil` ise ok gösterilmez (yığının kökü).
    ///   - closeLabel: X'in VoiceOver etiketi.
    ///   - onClose: X'e dokunuldu.
    public init(
        _ title: Text,
        backLabel: Text? = nil,
        onBack: (() -> Void)? = nil,
        closeLabel: Text,
        onClose: @escaping () -> Void
    ) {
        self.title = title
        self.backLabel = backLabel
        self.onBack = onBack
        leadingAction = nil
        trailing = .close(label: closeLabel, action: onClose)
    }

    /// Solda yuvarlak eylem düğmesi olan üst çubuk (yığının kökü).
    /// - Parameters:
    ///   - title: Başlık.
    ///   - leadingAction: Soldaki düğme.
    ///   - closeLabel: X'in VoiceOver etiketi.
    ///   - onClose: X'e dokunuldu.
    public init(_ title: Text, leadingAction: CircleAction, closeLabel: Text, onClose: @escaping () -> Void) {
        self.title = title
        backLabel = nil
        onBack = nil
        self.leadingAction = leadingAction
        trailing = .close(label: closeLabel, action: onClose)
    }

    /// Solda geri oku, sağda X yerine yuvarlak eylem düğmesi olan üst çubuk. Modalın kapatılması geri okuyla
    /// yapılır (ör. Hedefler: geri rotayı bırakır, sağda plan seçenekleri).
    /// - Parameters:
    ///   - title: Başlık.
    ///   - backLabel: Geri okunun VoiceOver etiketi.
    ///   - onBack: Geri okuna dokunuldu.
    ///   - trailingAction: Sağdaki düğme.
    public init(_ title: Text, backLabel: Text, onBack: @escaping () -> Void, trailingAction: CircleAction) {
        self.title = title
        self.backLabel = backLabel
        self.onBack = onBack
        leadingAction = nil
        trailing = .action(trailingAction)
    }

    public var body: some View {
        ZStack {
            title
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, sideWidth + Spacing.sm)

            HStack(spacing: 0) {
                if let onBack {
                    backButton(onBack).onGeometryChange(for: CGFloat.self, of: \.size.width, action: measure)
                } else if let leadingAction {
                    circleButton(leadingAction)
                        .onGeometryChange(for: CGFloat.self, of: \.size.width, action: measure)
                }
                Spacer(minLength: 0)
                trailingButton.onGeometryChange(for: CGFloat.self, of: \.size.width, action: measure)
            }
        }
        .frame(minHeight: Spacing.minTapTarget)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.lg)
        .padding(.bottom, Spacing.sm)
    }

    private func measure(_ width: CGFloat) {
        sideWidth = max(sideWidth, width)
    }

    /// Ok görsel olarak küçüktür; dokunma alanı `Spacing.minTapTarget` karesidir ve ok bu karenin
    /// soluna yaslanır.
    private func backButton(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            AppIcon.back
                .font(Typography.button)
                .foregroundStyle(Theme.textPrimary)
                .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(backLabel ?? Text(verbatim: ""))
    }

    @ViewBuilder private var trailingButton: some View {
        switch trailing {
        case .close(let label, let action):
            Button(action: action) {
                Self.circle(.close)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        case .action(let action):
            circleButton(action)
        }
    }

    private func circleButton(_ action: CircleAction) -> some View {
        Button(action: action.action) {
            Self.circle(action.icon, isEnabled: action.isEnabled)
                .overlay(alignment: .topTrailing) {
                    if action.showsIndicator {
                        Circle()
                            .fill(Theme.actionPrimary)
                            .frame(width: Self.indicatorDiameter, height: Self.indicatorDiameter)
                    }
                }
        }
        .buttonStyle(.plain)
        .disabled(!action.isEnabled)
        .accessibilityLabel(action.label)
    }

    /// X ve soldaki eylem düğmesinin ortak yüzeyi: kart zemininde daire.
    private static func circle(_ icon: AppIcon, isEnabled: Bool = true) -> some View {
        icon
            .font(Typography.buttonSmall)
            .foregroundStyle(isEnabled ? Theme.textPrimary : Theme.textDisabled)
            .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget)
            .background(Theme.backgroundCard, in: Circle())
            .contentShape(Circle())
    }
}

#if DEBUG
#Preview("ModalHeader") {
    VStack(spacing: Spacing.lg) {
        ModalHeader(Text(verbatim: "Plan options"), closeLabel: Text(verbatim: "Close"), onClose: {})
        ModalHeader(
            Text(verbatim: "Charging networks"),
            backLabel: Text(verbatim: "Back"),
            onBack: {},
            closeLabel: Text(verbatim: "Close"),
            onClose: {}
        )
        ModalHeader(
            Text(verbatim: "Charging stations"),
            leadingAction: .init(icon: .options, label: Text(verbatim: "More filters"), showsIndicator: true) {},
            closeLabel: Text(verbatim: "Close"),
            onClose: {}
        )
        ModalHeader(
            Text(verbatim: "Destinations"),
            backLabel: Text(verbatim: "Back"),
            onBack: {},
            trailingAction: .init(icon: .options, label: Text(verbatim: "Plan options")) {}
        )
    }
    .background(Theme.backgroundSheet)
}
#endif
