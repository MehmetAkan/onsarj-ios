import DesignSystem
import OnsarjDomain
import SwiftUI

/// Yerin fotoğrafları, yatay kayan şerit. Her fotoğrafın altında yazarı ve lisansı yazar (lisans şartı). Yüklenemeyen
/// fotoğraf `onFailure` ile bildirilir ve şeritten çıkar; yüklenirken gri yer tutucu görünür.
struct PlacePhotoStrip: View {
    let photos: [PlacePhoto]
    let onFailure: (PlacePhoto) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Spacing.sm) {
                ForEach(photos, id: \.self) { photo in
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        image(photo)
                        Text(verbatim: photo.attribution)
                            .font(Typography.captionSmall)
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(2)
                    }
                    .containerRelativeFrame(.horizontal, count: 4, span: 3, spacing: Spacing.sm)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 0, for: .scrollContent)
    }

    private func image(_ photo: PlacePhoto) -> some View {
        Color.clear
            .aspectRatio(4 / 3, contentMode: .fit)
            .background(Theme.backgroundCard)
            .overlay {
                AsyncImage(url: photo.url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        Color.clear.onAppear { onFailure(photo) }
                    case .empty:
                        Color.clear
                    @unknown default:
                        Color.clear
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.card))
            .accessibilityHidden(true)
    }
}
