import DesignSystem
import Localization
import LocationKit
import PushNotifications
import SwiftUI

/// İzin açıklama ekranı: ana harita ilk açıldığında sorulmamış her izni (konum, bildirim) kendi sayfasında anlatır.
///
/// Her sayfada üstte bir telefon çizimi, altında kısa bir başlık ve açıklama, en altta tek düğme vardır. "Devam"
/// sayfanın sistem penceresini açar; pencere kapanınca sıradaki sayfaya geçilir. Ekranı atlayan bir düğme yoktur (App
/// Store İnceleme Yönergeleri 5.1.1(iv)) ve ekran aşağı çekilerek kapatılamaz. Son pencere kapanınca, kullanıcının
/// kararı ne olursa olsun `onFinished` çağrılır.
public struct PermissionPrimerView: View {
    /// Çizimin, yazılar sığmadığında sayfa kaydırılırken koruduğu en küçük yüksekliğin ekran yüksekliğine oranı.
    private static let minimumIllustrationShare: CGFloat = 0.32

    @State private var model: PermissionPrimerModel
    private let onFinished: () -> Void

    /// - Parameters:
    ///   - items: Sorulacak izinler (`PermissionPrimerItem.pending`); boş olmamalıdır.
    ///   - locationSource: Konum izni.
    ///   - notificationPermission: Bildirim izni.
    ///   - onFinished: Son sistem penceresi kapandı; ekran kapanır.
    public init(
        items: [PermissionPrimerItem],
        locationSource: any LocationSource,
        notificationPermission: any NotificationPermission,
        onFinished: @escaping () -> Void
    ) {
        _model = State(
            initialValue: PermissionPrimerModel(
                items: items, locationSource: locationSource, notificationPermission: notificationPermission))
        self.onFinished = onFinished
    }

    public var body: some View {
        GeometryReader { proxy in
            if let item = model.current {
                page(item, minimumIllustrationHeight: proxy.size.height * Self.minimumIllustrationShare)
                    .id(item)
                    .transition(
                        .asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)))
            }
        }
        .animation(.easeInOut, value: model.index)
        .safeAreaInset(edge: .bottom) { actions }
        .background(Theme.backgroundPrimary.ignoresSafeArea())
        .interactiveDismissDisabled()
    }

    /// Bir iznin sayfası. Yazılar sığarsa çizim kalan alanı doldurur; sığmazsa (küçük ekran, büyük yazı) sayfa kayar
    /// ve çizim en küçük yüksekliğinde kalır.
    private func page(_ item: PermissionPrimerItem, minimumIllustrationHeight: CGFloat) -> some View {
        ViewThatFits(in: .vertical) {
            VStack(spacing: Spacing.xl) {
                illustration(item)
                    .frame(minHeight: minimumIllustrationHeight, maxHeight: .infinity)
                texts(item)
            }
            ScrollView {
                VStack(spacing: Spacing.xl) {
                    illustration(item)
                        .frame(height: minimumIllustrationHeight)
                    texts(item)
                }
            }
        }
        .padding(.top, Spacing.xl)
    }

    @ViewBuilder
    private func illustration(_ item: PermissionPrimerItem) -> some View {
        switch item {
        case .location: PrimerPhoneFrame { PrimerMapScreen() }
        case .notifications: PrimerPhoneFrame { PrimerNotificationScreen() }
        }
    }

    private func texts(_ item: PermissionPrimerItem) -> some View {
        VStack(spacing: Spacing.md) {
            Text(titleKey(item), bundle: .onsarj)
                .font(Typography.title)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(messageKey(item), bundle: .onsarj)
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.bottom, Spacing.lg)
    }

    private var actions: some View {
        VStack(spacing: Spacing.lg) {
            if model.items.count > 1 {
                PageIndicator(count: model.items.count, currentIndex: model.index)
            }
            PrimaryButton("permissions.primer.continue", bundle: .onsarj) {
                Task {
                    if await model.continueTapped() { onFinished() }
                }
            }
            .disabled(model.isRequesting)
            .accessibilityIdentifier("permissions.primer.continue")
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.sm)
        .background(Theme.backgroundPrimary)
    }

    private func titleKey(_ item: PermissionPrimerItem) -> LocalizedStringKey {
        switch item {
        case .location: "permissions.primer.location.title"
        case .notifications: "permissions.primer.notifications.title"
        }
    }

    private func messageKey(_ item: PermissionPrimerItem) -> LocalizedStringKey {
        switch item {
        case .location: "permissions.primer.location.message"
        case .notifications: "permissions.primer.notifications.message"
        }
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi: iPhone SE ve Pro Max × Large ve xxxLarge; ayrıca koyu tema, İngilizce ve bildirim
/// sayfası.
struct PermissionPrimerViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]

    static var previews: some View {
        Group {
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    screen(PermissionPrimerItem.allCases)
                        .dynamicTypeSize(typeSize)
                        .previewDevice(PreviewDevice(rawValue: device))
                        .previewDisplayName("\(device) · \(typeSize)")
                }
            }
            screen(PermissionPrimerItem.allCases)
                .preferredColorScheme(.dark)
                .previewDisplayName("Koyu tema")
            screen(PermissionPrimerItem.allCases)
                .environment(\.locale, Locale(identifier: "en"))
                .previewDisplayName("İngilizce")
            screen([.notifications])
                .previewDisplayName("Yalnızca bildirim")
            screen([.notifications])
                .preferredColorScheme(.dark)
                .previewDisplayName("Yalnızca bildirim · koyu")
        }
    }

    private static func screen(_ items: [PermissionPrimerItem]) -> some View {
        PermissionPrimerView(
            items: items,
            locationSource: PreviewLocationSource(),
            notificationPermission: PreviewNotificationPermission(),
            onFinished: {}
        )
    }
}

/// Önizlemede izin penceresi açmayan bildirim izni.
@MainActor
private final class PreviewNotificationPermission: NotificationPermission {
    func authorization() async -> NotificationAuthorization { .notDetermined }
    func requestAuthorization() async -> NotificationAuthorization { .notDetermined }
}
#endif
