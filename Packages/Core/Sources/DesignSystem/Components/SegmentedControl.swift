import SwiftUI

/// Birbirini dışlayan birkaç seçenekten birini seçtiren parçalı denetim.
///
/// Sistem `Picker(.segmented)` yerine kullanılır (CLAUDE.md 2.9): seçili parça tasarımda belirgin
/// dolguludur (`Theme.actionPrimary` üzerinde `Theme.onActionPrimary`). Sistem denetiminde seçili
/// parçanın dolgusu ve yazı tipi yalnızca `UISegmentedControl.appearance()` ile, uygulamanın tamamında
/// değiştirilebilir; iOS 26'da görünümü de sürümden sürüme değişir ve büyük yazıda metin sarmaz.
///
/// İki biçimi vardır: köşeleri yuvarlatılmış dikdörtgen (varsayılan; ayarlar ve plan seçenekleri) ve kapsül
/// (sekme gibi kullanıldığında, ör. Kaydedilenler). Parçanın etiketinin solunda isteğe bağlı bir simge durabilir.
///
/// Parçalar eşit genişliktedir; uzun etiket büyük yazıda alt satıra sarar ve tüm parçalar aynı
/// yükseklikte kalır. Her parça bir düğmedir; VoiceOver seçili parçayı "seçili" diye okur.
///
/// ```swift
/// SegmentedControl(selection: $strategy, segments: [
///     .init(.optimal, title: "plan.chargeStops.optimal"),
///     .init(.fewer, title: "plan.chargeStops.fewer"),
/// ], bundle: .onsarj)
/// ```
public struct SegmentedControl<Value: Hashable>: View {
    /// Tek bir parça: değeri, etiketinin String Catalog anahtarı ve isteğe bağlı simgesi.
    public struct Segment {
        let value: Value
        let titleKey: LocalizedStringKey
        let icon: AppIcon?

        public init(_ value: Value, title titleKey: LocalizedStringKey, icon: AppIcon? = nil) {
            self.value = value
            self.titleKey = titleKey
            self.icon = icon
        }
    }

    /// Denetimin ve seçili parçanın biçimi.
    public enum Style {
        /// Köşeleri yuvarlatılmış dikdörtgen.
        case rounded
        /// Kapsül; sekme olarak kullanılır.
        case capsule
    }

    @Binding private var selection: Value
    private let segments: [Segment]
    private let bundle: Bundle?
    private let style: Style

    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - selection: Seçili değer.
    ///   - segments: Soldan sağa parçalar.
    ///   - bundle: Etiketlerin bulunduğu paket; özellik modülleri `.onsarj` verir.
    ///   - style: Biçim; varsayılan köşeleri yuvarlatılmış dikdörtgen.
    public init(selection: Binding<Value>, segments: [Segment], bundle: Bundle? = nil, style: Style = .rounded) {
        _selection = selection
        self.segments = segments
        self.bundle = bundle
        self.style = style
    }

    public var body: some View {
        HStack(spacing: Spacing.xs) {
            ForEach(segments.indices, id: \.self) { index in
                segmentButton(segments[index])
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(Spacing.xs)
        .background(Theme.backgroundCard, in: trackShape)
        .animation(reduceMotion ? nil : .snappy, value: selection)
        .accessibilityElement(children: .contain)
    }

    private func segmentButton(_ segment: Segment) -> some View {
        let isSelected = segment.value == selection
        return Button {
            selection = segment.value
        } label: {
            label(of: segment)
                .foregroundStyle(isSelected ? Theme.onActionPrimary : Theme.textPrimary)
                .padding(.horizontal, Spacing.sm)
                .padding(.vertical, Spacing.sm)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .frame(minHeight: Spacing.minTapTarget - 2 * Spacing.xs)
                .background {
                    if isSelected {
                        selectionShape
                            .fill(Theme.actionPrimary)
                            .matchedGeometryEffect(id: "selection", in: namespace)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func label(of segment: Segment) -> some View {
        HStack(spacing: Spacing.sm) {
            if let icon = segment.icon {
                icon.accessibilityHidden(true)
            }
            Text(segment.titleKey, bundle: bundle)
                .multilineTextAlignment(.center)
        }
        .font(Typography.buttonSmall)
    }

    private var trackShape: AnyShape {
        switch style {
        case .rounded: AnyShape(RoundedRectangle(cornerRadius: Radius.field))
        case .capsule: AnyShape(Capsule())
        }
    }

    private var selectionShape: AnyShape {
        switch style {
        case .rounded: AnyShape(RoundedRectangle(cornerRadius: Radius.chip))
        case .capsule: AnyShape(Capsule())
        }
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi: iPhone SE ve Pro Max × `Large` ve `xxxLarge` × açık ve koyu.
struct SegmentedControlPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let schemes: [ColorScheme] = [.light, .dark]

    static var previews: some View {
        ForEach(devices, id: \.self) { device in
            ForEach(typeSizes, id: \.self) { typeSize in
                ForEach(schemes, id: \.self) { scheme in
                    Host()
                        .environment(\.dynamicTypeSize, typeSize)
                        .preferredColorScheme(scheme)
                        .previewDevice(PreviewDevice(rawValue: device))
                        .previewDisplayName("\(device) · \(typeSize) · \(scheme == .dark ? "koyu" : "açık")")
                }
            }
        }
    }

    private struct Host: View {
        @State private var selection = 0
        @State private var tab = 0

        var body: some View {
            VStack(spacing: Spacing.lg) {
                SegmentedControl(
                    selection: $selection,
                    segments: [.init(0, title: "Optimal"), .init(1, title: "Fewer"), .init(2, title: "Fewest")]
                )
                SegmentedControl(
                    selection: $tab,
                    segments: [
                        .init(0, title: "Saved plans", icon: .savedPlansTab),
                        .init(1, title: "Recent plans", icon: .history),
                    ],
                    style: .capsule
                )
            }
            .padding(Spacing.screenMargin)
            .frame(maxHeight: .infinity)
            .background(Theme.backgroundSheet)
        }
    }
}
#endif
