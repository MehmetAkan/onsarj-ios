// Geçici veri (K-23, K-26): backend hazır olana kadar profil fotoğrafı uç noktaları bu fixture'dan gelir; backend
// bağlanınca dosya silinir.
#if DEBUG
import Foundation
import ImageIO
import Networking
import UniformTypeIdentifiers

/// Profil fotoğrafı (`PUT`/`DELETE /me/avatar`), sözleşmedeki gibi: tek `image` alanlı çok parçalı form; JPEG ya da
/// PNG (içerikten), en çok 5 MB (`413 image_too_large`) ve 16 megapiksel (`422`); başka biçim `415
/// unsupported_image_type`. Fotoğraf ortadan kare kırpılıp 512 piksellik JPEG olarak geçici klasöre yazılır, her
/// yüklemede adres değişir; adres `file://`'dır (eşleme fixture kipinde `file` adreslerini kabul eder). Silmek fotoğraf
/// yoksa da `200`'dür.
extension FixtureAuthBackend {
    static let avatarMaxBytes = 5_242_880
    static let avatarMaxPixels = 16_000_000
    static let avatarSide = 512

    func setAvatar(_ request: URLRequest, bearer: String?) -> FixtureTransport.Response {
        guard let user = user(for: bearer) else { return .error(401, code: "invalid_token") }
        guard user.kind == .registered else { return .error(403, code: "registration_required") }
        guard let image = Self.multipartFile(in: request) else { return .error(400, code: "invalid_multipart") }
        guard image.count <= Self.avatarMaxBytes else { return .error(413, code: "image_too_large") }
        guard let source = CGImageSourceCreateWithData(image as CFData, nil),
            let type = CGImageSourceGetType(source).map({ UTType($0 as String) }),
            type == .jpeg || type == .png
        else { return .error(415, code: "unsupported_image_type") }
        guard Self.pixelCount(of: source) <= Self.avatarMaxPixels else {
            return .error(422, code: "validation_failed", field: AuthRequests.avatarField)
        }
        guard let url = Self.writeAvatar(from: source) else { return .error(415, code: "unsupported_image_type") }
        let updated = replaceAvatar(of: user, with: url)
        return .json(200, Self.userJSON(updated))
    }

    func deleteAvatar(bearer: String?) -> FixtureTransport.Response {
        guard let user = user(for: bearer) else { return .error(401, code: "invalid_token") }
        guard user.kind == .registered else { return .error(403, code: "registration_required") }
        return .json(200, Self.userJSON(replaceAvatar(of: user, with: nil)))
    }

    /// Eski dosya silinir (sözleşmede eski adres `404` olur).
    private func replaceAvatar(of user: User, with url: URL?) -> User {
        let old = state.withLock { state -> URL? in
            let old = state.users[user.id]?.avatarURL
            state.users[user.id]?.avatarURL = url
            return old
        }
        if let old { try? FileManager.default.removeItem(at: old) }
        return state.withLock { $0.users[user.id] } ?? user
    }

    private static func pixelCount(of source: CGImageSource) -> Int {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let width = properties?[kCGImagePropertyPixelWidth] as? Int ?? 0
        let height = properties?[kCGImagePropertyPixelHeight] as? Int ?? 0
        return width * height
    }

    /// Yönü uygulanmış, ortadan kare kırpılmış 512 piksellik JPEG; üst veri yazılmaz.
    private static func writeAvatar(from source: CGImageSource) -> URL? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: avatarSide * 4,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let side = min(image.width, image.height)
        let crop = CGRect(x: (image.width - side) / 2, y: (image.height - side) / 2, width: side, height: side)
        guard let square = image.cropping(to: crop), let resized = resize(square, to: avatarSide) else { return nil }
        let url = FileManager.default.temporaryDirectory.appending(path: "fixture-avatar-\(UUID().uuidString).jpg")
        guard
            let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(destination, resized, nil)
        return CGImageDestinationFinalize(destination) ? url : nil
    }

    private static func resize(_ image: CGImage, to side: Int) -> CGImage? {
        let context = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        context?.interpolationQuality = .high
        context?.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        return context?.makeImage()
    }

    /// Çok parçalı gövdedeki `image` alanının içeriği; biçim bozuksa `nil`.
    static func multipartFile(in request: URLRequest) -> Data? {
        guard let body = request.httpBody,
            let type = request.value(forHTTPHeaderField: "Content-Type"), type.hasPrefix("multipart/form-data"),
            let boundary = type.components(separatedBy: "boundary=").last, !boundary.isEmpty,
            let fieldRange = body.range(of: Data("name=\"\(AuthRequests.avatarField)\"".utf8)),
            let headerEnd = body.range(of: Data("\r\n\r\n".utf8), in: fieldRange.upperBound..<body.endIndex),
            let end = body.range(of: Data("\r\n--\(boundary)".utf8), in: headerEnd.upperBound..<body.endIndex)
        else { return nil }
        return body.subdata(in: headerEnd.upperBound..<end.lowerBound)
    }
}
#endif
