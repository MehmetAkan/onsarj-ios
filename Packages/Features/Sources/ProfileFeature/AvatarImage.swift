import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Seçilen fotoğrafı yüklemeye hazırlar (`PUT /me/avatar`): sunucu HEIC kabul etmez, en çok 5 MB ve 16 megapiksel
/// ister.
///
/// - Her biçim (HEIC dahil) çözülür, EXIF yönü uygulanır ve uzun kenar en çok `maxPixelSize`'a küçültülür (büyütülmez).
/// - JPEG olarak yeniden kodlanır; kaynak üst verisi (EXIF, GPS, TIFF, yön) taşınmaz, yalnızca piksel yazılır.
/// - Dosya `maxBytes`'ı aşarsa kalite adım adım düşürülür; yine aşarsa ya da fotoğraf çözülemezse `nil`.
enum AvatarImage {
    /// Sözleşmenin önerdiği uzun kenar.
    static let maxPixelSize = 2048
    /// Sözleşmenin sınırı (5 MB).
    static let maxBytes = 5_242_880
    static let qualities = [0.85, 0.7, 0.55, 0.4]

    static func jpeg(from data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return qualities.lazy
            .compactMap { encoded(image, quality: $0) }
            .first { $0.count <= maxBytes }
    }

    private static func encoded(_ image: CGImage, quality: Double) -> Data? {
        let output = NSMutableData()
        guard
            let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        let properties: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: quality]
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        return CGImageDestinationFinalize(destination) ? output as Data : nil
    }
}
