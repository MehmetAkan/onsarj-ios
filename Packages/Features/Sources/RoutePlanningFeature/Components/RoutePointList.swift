import DesignSystem
import OnsarjDomain
import SwiftUI

/// Hedefler'deki nokta listesi: tek kutu, satırlar arasında `InsetDivider`. Satırlar soldaki tutamaçtan
/// sürüklenerek sıralanır.
///
/// Sürüklenen satır parmağı izler; üzerinden geçtiği satırlar onun yerine kayar. Parmak kalkınca satırın
/// bırakıldığı sıra `onMove(from:to:)` ile bildirilir (`to`, taşımadan sonraki sıra). Satırların yüksekliği
/// farklı olabilir (alt başlık, yazı boyutu); hesap ölçülen yüksekliklerle yapılır.
struct RoutePointList: View {
    let points: [RoutePoint]
    let isLocationAvailable: Bool
    let showsRemove: Bool
    let onTap: (RoutePoint.ID) -> Void
    let onRemove: (RoutePoint.ID) -> Void
    let onMove: (_ from: Int, _ to: Int) -> Void

    /// Sürüklenen satır: başladığı sıra ve dikey yer değiştirme.
    private struct Drag: Equatable {
        let id: RoutePoint.ID
        let from: Int
        var translation: CGFloat
    }

    @State private var drag: Drag?
    @State private var heights: [RoutePoint.ID: CGFloat] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(points.enumerated()), id: \.element.id) { index, point in
                VStack(spacing: 0) {
                    if index > 0 {
                        InsetDivider()
                    }
                    row(point, at: index)
                }
                .background(Theme.backgroundCard)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { heights[point.id] = $0 }
                .offset(y: offset(for: point.id, at: index))
                .zIndex(drag?.id == point.id ? 1 : 0)
            }
        }
        .background(Theme.backgroundCard)
        .clipShape(RoundedRectangle(cornerRadius: Radius.card))
        .animation(reduceMotion ? nil : .snappy, value: targetIndex)
    }

    private func row(_ point: RoutePoint, at index: Int) -> some View {
        RoutePointRow(
            point: point,
            role: role(at: index),
            isLocationAvailable: isLocationAvailable,
            showsRemove: showsRemove,
            onTap: { onTap(point.id) },
            onRemove: { onRemove(point.id) },
            onMoveUp: index > 0 ? { onMove(index, index - 1) } : nil,
            onMoveDown: index < points.count - 1 ? { onMove(index, index + 1) } : nil,
            handleGesture: AnyGesture(handleGesture(for: point.id, at: index).map { _ in () })
        )
    }

    private func role(at index: Int) -> RoutePointRow.Role {
        switch index {
        case 0: .start
        case points.count - 1: .destination
        default: .stop
        }
    }

    // MARK: - Sürükleme

    private func handleGesture(for id: RoutePoint.ID, at index: Int) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                drag = Drag(id: id, from: drag?.from ?? index, translation: value.translation.height)
            }
            .onEnded { _ in
                guard let drag else { return }
                let target = targetIndex ?? drag.from
                withAnimation(reduceMotion ? nil : .snappy) {
                    self.drag = nil
                    if target != drag.from {
                        onMove(drag.from, target)
                    }
                }
            }
    }

    /// Sürüklenen satırın bırakılırsa gideceği sıra: satırın ortası hangi satırın aralığındaysa o.
    private var targetIndex: Int? {
        guard let drag else { return nil }
        let tops = rowTops
        let draggedHeight = height(at: drag.from)
        let center = tops[drag.from] + draggedHeight / 2 + drag.translation
        for index in points.indices where center < tops[index] + height(at: index) {
            return index
        }
        return points.count - 1
    }

    /// Satırın kayması: sürüklenen satır parmağı izler; aradaki satırlar onun yüksekliği kadar yer açar.
    private func offset(for id: RoutePoint.ID, at index: Int) -> CGFloat {
        guard let drag, let target = targetIndex else { return 0 }
        if id == drag.id { return drag.translation }
        let draggedHeight = height(at: drag.from)
        if drag.from < target, (drag.from + 1...target).contains(index) { return -draggedHeight }
        if target < drag.from, (target..<drag.from).contains(index) { return draggedHeight }
        return 0
    }

    /// Satırların sürüklemeden önceki üst kenarları, listenin üstüne göre.
    private var rowTops: [CGFloat] {
        points.indices.reduce(into: [CGFloat]()) { tops, index in
            tops.append(index == 0 ? 0 : tops[index - 1] + height(at: index - 1))
        }
    }

    private func height(at index: Int) -> CGFloat {
        heights[points[index].id] ?? Spacing.minTapTarget
    }
}
