import SwiftUI

/// Bir kaydın seçenekleri: kartın üç nokta düğmesiyle açılan, alttan yükselen gruplanmış menü.
///
/// Üstte kaydın adı (ve varsa simgesi), altında açık gri gruplar durur. Yıkıcı seçenek (ör. "Sil") kırmızı yazılır
/// ve kendi grubunda durur. Bir seçeneğe dokunmak menüyü kapatır, ardından eylemi çağırır.
///
/// ```swift
/// content.actionMenu($menu)
/// menu = ActionMenu(title: Text(plan.name), groups: [[open, rename], [delete]])
/// ```
public struct ActionMenu {
    public let title: Text
    public let icon: AppIcon?
    public let groups: [[ActionMenuItem]]

    /// - Parameters:
    ///   - title: Kaydın adı.
    ///   - icon: Adın solundaki simge.
    ///   - groups: Seçenek grupları, yukarıdan aşağıya.
    public init(title: Text, icon: AppIcon? = nil, groups: [[ActionMenuItem]]) {
        self.title = title
        self.icon = icon
        self.groups = groups
    }
}

/// Menüdeki bir seçenek.
public struct ActionMenuItem: Identifiable {
    public enum Role: Sendable {
        case standard
        /// Geri alınamayan ya da kayıp doğuran eylem; kırmızı yazılır.
        case destructive
    }

    public let id: String
    public let title: Text
    public let icon: AppIcon
    public let role: Role
    public let action: () -> Void

    /// - Parameters:
    ///   - id: Satırın kimliği; UI testlerinde erişilebilirlik kimliği olarak da kullanılır.
    ///   - title: Seçeneğin adı.
    ///   - icon: Adın solundaki simge.
    ///   - role: Seçeneğin türü.
    ///   - action: Menü kapandıktan sonra çağrılır.
    public init(
        id: String, title: Text, icon: AppIcon, role: Role = .standard, action: @escaping () -> Void
    ) {
        self.id = id
        self.title = title
        self.icon = icon
        self.role = role
        self.action = action
    }
}

extension View {
    /// `menu` doluyken içeriğin üstünde, karartılmış zeminle alttan yükselen menüyü gösterir. Zemine dokunmak ya da
    /// VoiceOver'ın "geri" hareketi menüyü kapatır.
    public func actionMenu(_ menu: Binding<ActionMenu?>) -> some View {
        modifier(ActionMenuModifier(menu: menu))
    }
}

private struct ActionMenuModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var menu: ActionMenu?

    func body(content: Content) -> some View {
        content.overlay {
            ZStack(alignment: .bottom) {
                if menu != nil {
                    Theme.scrim
                        .ignoresSafeArea()
                        .onTapGesture { dismiss(then: nil) }
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
                if let menu {
                    ActionMenuCard(
                        menu: menu,
                        onSelect: { item in dismiss(then: item.action) },
                        onDismiss: { dismiss(then: nil) }
                    )
                    .padding(.horizontal, Spacing.sm)
                    .padding(.bottom, Spacing.sm)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape) { dismiss(then: nil) }
                }
            }
            .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.3), value: menu != nil)
        }
    }

    private func dismiss(then action: (() -> Void)?) {
        menu = nil
        action?()
    }
}

/// Menünün kendisi: tek beyaz yüzey. Üstte tutamak, simge ve kaydın adı; altında açık gri, yuvarlak köşeli
/// gruplar. Gölge ve iç içe kart yoktur: gruplar zeminden yalnızca tonla ayrılır. Aşağı sürüklemek menüyü kapatır.
private struct ActionMenuCard: View {
    let menu: ActionMenu
    let onSelect: (ActionMenuItem) -> Void
    let onDismiss: () -> Void

    @State private var dragOffset: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            grabber
            header
            VStack(spacing: Spacing.sm) {
                ForEach(menu.groups.indices, id: \.self) { index in
                    group(menu.groups[index])
                }
            }
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.bottom, Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.sheet))
        .offset(y: dragOffset)
        .gesture(dismissDrag)
    }

    private var grabber: some View {
        Capsule()
            .fill(Theme.indicatorInactive)
            .frame(width: Spacing.xxl, height: Spacing.xs)
            .padding(.top, Spacing.sm)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }

    private var header: some View {
        HStack(spacing: Spacing.md) {
            if let icon = menu.icon {
                icon
                    .font(Typography.body)
                    .foregroundStyle(Theme.textPrimary)
                    .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                    .background(Theme.backgroundCard, in: Circle())
            }
            menu.title
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(2)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func group(_ items: [ActionMenuItem]) -> some View {
        VStack(spacing: 0) {
            ForEach(items) { item in
                row(item)
                if item.id != items.last?.id {
                    Divider()
                        .overlay(Theme.borderSubtle)
                        .padding(.leading, Spacing.xxxl + Spacing.sm)
                }
            }
        }
        .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
    }

    private func row(_ item: ActionMenuItem) -> some View {
        Button {
            onSelect(item)
        } label: {
            HStack(spacing: Spacing.md) {
                item.icon
                    .frame(minWidth: Spacing.xl)
                item.title
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(Typography.body)
            .foregroundStyle(item.role == .destructive ? Theme.textError : Theme.textPrimary)
            .padding(.horizontal, Spacing.lg)
            .frame(minHeight: Spacing.minTapTarget + Spacing.md)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(item.id)
    }

    /// Yalnızca aşağı doğru izler; tutamağın boyunu aşan bir sürükleme (ya da hızlı fırlatma) menüyü kapatır,
    /// kısa olanı yerine geri bırakır.
    private var dismissDrag: some Gesture {
        DragGesture()
            .onChanged { value in dragOffset = max(0, value.translation.height) }
            .onEnded { value in
                if max(value.translation.height, value.predictedEndTranslation.height) > Spacing.xxxl * 2 {
                    onDismiss()
                } else {
                    withAnimation(.smooth(duration: 0.2)) { dragOffset = 0 }
                }
            }
    }
}

#if DEBUG
#Preview("ActionMenu") {
    let menu = ActionMenu(
        title: Text(verbatim: "Antalya → Gaziantep"), icon: .saved,
        groups: [
            [
                ActionMenuItem(id: "open", title: Text(verbatim: "Planı aç"), icon: .open) {},
                ActionMenuItem(id: "rename", title: Text(verbatim: "Adı düzenle"), icon: .edit) {},
            ],
            [ActionMenuItem(id: "delete", title: Text(verbatim: "Sil"), icon: .delete, role: .destructive) {}],
        ])
    return Theme.backgroundSheet
        .ignoresSafeArea()
        .actionMenu(.constant(menu))
}
#endif
