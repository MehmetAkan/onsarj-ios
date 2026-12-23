import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@testable import ProfileFeature

/// Profil fotoğrafının hazırlanması: JPEG, yön uygulanmış, en çok 2048 piksel, konum ve EXIF yok.
@Suite("Profil fotoğrafı hazırlama")
struct AvatarImageTests {
    /// Düz renkli, GPS ve EXIF taşıyan, verilen yönde fotoğraf (HEIC'i çözebilen her makinede HEIC denenir).
    private static func photo(width: Int, height: Int, orientation: Int, type: UTType) throws -> Data {
        let context = try #require(
            CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(CGColor(red: 0.8, green: 0.3, blue: 0.2, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil))
        let properties: [CFString: Any] = [
            kCGImagePropertyOrientation: orientation,
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 36.88, kCGImagePropertyGPSLongitude: 30.70],
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifLensModel: "Test lens"],
        ]
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    private static func properties(of data: Data) throws -> [CFString: Any] {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        #expect(CGImageSourceGetType(source) as String? == UTType.jpeg.identifier)
        return try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    }

    @Test("Büyük ve döndürülmüş fotoğraf: yön uygulanır, uzun kenar 2048, GPS ve EXIF atılır")
    func resizesAndStripsMetadata() throws {
        let input = try Self.photo(width: 4000, height: 3000, orientation: 6, type: .jpeg)
        let source = try #require(CGImageSourceCreateWithData(input as CFData, nil))
        let inputProperties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        #expect(inputProperties[kCGImagePropertyGPSDictionary] != nil, "Girdi konum taşır")

        let output = try #require(AvatarImage.jpeg(from: input))
        let properties = try Self.properties(of: output)
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == 1536)
        #expect(properties[kCGImagePropertyPixelHeight] as? Int == AvatarImage.maxPixelSize)
        #expect(properties[kCGImagePropertyGPSDictionary] == nil)
        #expect((properties[kCGImagePropertyExifDictionary] as? [CFString: Any])?[kCGImagePropertyExifLensModel] == nil)
        #expect((properties[kCGImagePropertyOrientation] as? Int ?? 1) == 1)
        #expect(output.count <= AvatarImage.maxBytes)
    }

    @Test("Küçük PNG büyütülmez, JPEG'e çevrilir")
    func convertsSmallPNG() throws {
        let output = try #require(
            AvatarImage.jpeg(from: try Self.photo(width: 300, height: 200, orientation: 1, type: .png)))
        let properties = try Self.properties(of: output)
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == 300)
        #expect(properties[kCGImagePropertyPixelHeight] as? Int == 200)
    }

    @Test("HEIC JPEG'e çevrilir")
    func convertsHEIC() throws {
        let output = try #require(
            AvatarImage.jpeg(from: try Self.photo(width: 640, height: 480, orientation: 1, type: .heic)))
        #expect(try Self.properties(of: output)[kCGImagePropertyPixelWidth] as? Int == 640)
    }

    @Test("Fotoğraf olmayan veri nil")
    func rejectsNonImage() {
        #expect(AvatarImage.jpeg(from: Data("not an image".utf8)) == nil)
    }
}
