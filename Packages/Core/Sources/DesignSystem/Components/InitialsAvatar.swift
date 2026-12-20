import SwiftUI

/// Kişi rozeti: nötr gri geçişli daire, içinde baş harfler; baş harf yoksa kişi simgesi.
/// Kayıttaki ad adımı, Ayarlar'daki profil kartı ve Profili düzenle aynı rozeti kullanır.
///
/// Baş harfleri çağıran hesaplar (`NameInitials`). Yazı tipi rozetin büyüklüğüne göre verilir. Süslemedir; ekran
/// okuyucudan gizlidir, kişinin adı yanındaki metinde okunur.
///
/// ```swift
/// InitialsAvatar(initials: "AK", font: Typography.display)
///     .frame(width: badgeSize, height: badgeSize)
/// ```
public struct InitialsAvatar: View {
    private let initials: String
    private let font: Font

    public init(initials: String, font: Font) {
        self.initials = initials
        self.font = font
    }

    public var body: some View {
        ZStack {
            Circle().fill(Self.gradient)
            if initials.isEmpty {
                AppIcon.person.font(font)
            } else {
                Text(verbatim: initials).font(font)
            }
        }
        .foregroundStyle(Theme.onAvatar)
        .overlay(Circle().strokeBorder(Theme.avatarBorder))
        .animation(.snappy, value: initials.isEmpty)
        .accessibilityHidden(true)
    }

    private static let gradient = LinearGradient(
        colors: [Theme.avatarGradientStart, Theme.avatarGradientEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

#if DEBUG
/// Boş ve dolu, açık ve koyu temada.
struct InitialsAvatarPreviews: PreviewProvider {
    static var previews: some View {
        ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
            HStack(spacing: Spacing.lg) {
                InitialsAvatar(initials: "", font: Typography.display)
                    .frame(width: Spacing.xxxl * 2, height: Spacing.xxxl * 2)
                InitialsAvatar(initials: "AK", font: Typography.display)
                    .frame(width: Spacing.xxxl * 2, height: Spacing.xxxl * 2)
                InitialsAvatar(initials: "MY", font: Typography.headline)
                    .frame(width: Spacing.xxl + Spacing.lg, height: Spacing.xxl + Spacing.lg)
            }
            .padding(Spacing.lg)
            .background(Theme.backgroundPrimary)
            .preferredColorScheme(scheme)
            .previewDisplayName(scheme == .light ? "açık" : "koyu")
        }
    }
}
#endif
