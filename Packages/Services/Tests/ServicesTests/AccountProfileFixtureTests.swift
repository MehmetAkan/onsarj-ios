#if DEBUG
import Foundation
import ImageIO
import Networking
import Testing
import UniformTypeIdentifiers

@testable import AuthService

/// Profil (1.5.0): ad ve soyad kuralları ve profil fotoğrafı; istekler (`AuthRequests`) bellekteki hesap fixture'ına
/// (`FixtureAuthBackend`, kayıtlı ve yalnızca `full_name`'i olan eski hesap) gider.
@Suite("Profil: ad, soyad ve fotoğraf")
struct AccountProfileFixtureTests {
    private struct SessionTokens: AccessTokenProviding {
        let token: String?

        func accessToken() async -> String? { token }

        func refreshedAccessToken(replacing rejected: String) async throws -> String {
            throw APIError.offline
        }
    }

    private let client: APIClient

    init() {
        let backend = FixtureAuthBackend(scenario: .registered)
        client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: backend.routes),
            tokens: SessionTokens(token: backend.initialSession?.tokens.accessToken))
    }

    private static func names(_ full: String?, _ given: String?, _ family: String?) -> FixtureNameUpdate.Names {
        FixtureNameUpdate.Names(full: full, given: given, family: family)
    }

    @Test("Ad ve soyad: full_name türetilir, boş soyad siler, ad silinemez, 80 sınırı ve alan karışımı 422")
    func nameRules() {
        let legacy = Self.names("Mehmet Ali Yılmaz", nil, nil)
        #expect(
            FixtureNameUpdate.apply(["given_name": " Mehmet  Ali ", "family_name": "Yılmaz"], to: legacy)
                == .success(Self.names("Mehmet Ali Yılmaz", "Mehmet Ali", "Yılmaz")))
        #expect(
            FixtureNameUpdate.apply(["family_name": "Kaya"], to: legacy)
                == .failure(FixtureNameUpdate.Rejection(field: "given_name")))
        let split = Self.names("Ayşe Kaya", "Ayşe", "Kaya")
        #expect(FixtureNameUpdate.apply(["family_name": ""], to: split) == .success(Self.names("Ayşe", "Ayşe", nil)))
        #expect(
            FixtureNameUpdate.apply(["given_name": ""], to: split)
                == .failure(FixtureNameUpdate.Rejection(field: "given_name")))
        let long = String(repeating: "a", count: 40)
        #expect(
            FixtureNameUpdate.apply(["given_name": long, "family_name": long], to: split)
                == .failure(FixtureNameUpdate.Rejection(field: "given_name")))
        #expect(
            FixtureNameUpdate.apply(["full_name": "Ayşe Kaya", "given_name": "Ayşe"], to: split)
                == .failure(FixtureNameUpdate.Rejection(field: "full_name")))
        #expect(FixtureNameUpdate.apply(["full_name": "Ayşe Kaya"], to: split) == .success(split))
        #expect(
            FixtureNameUpdate.apply(["full_name": "Ayşe Can"], to: split) == .success(Self.names("Ayşe Can", nil, nil)))
    }

    @Test("PATCH /me ad ve soyadı birlikte gönderir; eski hesapta yanıt ayrı alanları taşır")
    func updatesName() async throws {
        let before = try await client.send(AuthRequests.me)
        #expect(before.givenName == nil)
        #expect(before.fullName == FixtureAuthBackend.registeredName)
        let user = try await client.send(AuthRequests.updateName(given: "Ayşe", family: "Kaya"))
        #expect(user.fullName == "Ayşe Kaya")
        #expect(user.givenName == "Ayşe")
        #expect(user.familyName == "Kaya")
    }

    @Test("Fotoğraf yüklenir (adres her yüklemede değişir) ve silinir")
    func uploadsAndDeletesAvatar() async throws {
        let first = try await client.send(AuthRequests.setAvatar(jpeg: try Self.image(width: 800, height: 600)))
        let url = try #require(first.avatarURL.flatMap(URL.init(string:)))
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        #expect(properties?[kCGImagePropertyPixelWidth] as? Int == FixtureAuthBackend.avatarSide)
        #expect(properties?[kCGImagePropertyPixelHeight] as? Int == FixtureAuthBackend.avatarSide)
        let second = try await client.send(AuthRequests.setAvatar(jpeg: try Self.image(width: 100, height: 100)))
        #expect(second.avatarURL != first.avatarURL)
        #expect(!FileManager.default.fileExists(atPath: url.path()))
        let deleted = try await client.send(AuthRequests.deleteAvatar)
        #expect(deleted.avatarURL == nil)
    }

    @Test("JPEG ya da PNG olmayan dosya 415, 5 MB'tan büyük 413")
    func rejectsInvalidImages() async throws {
        let unsupported = await #expect(throws: APIError.self) {
            try await client.send(AuthRequests.setAvatar(jpeg: Data("not an image".utf8)))
        }
        #expect(Self.status(of: unsupported) == 415)
        let large = Data(count: FixtureAuthBackend.avatarMaxBytes + 1)
        let tooLarge = await #expect(throws: APIError.self) {
            try await client.send(AuthRequests.setAvatar(jpeg: large))
        }
        #expect(Self.status(of: tooLarge) == 413)
    }

    private static func status(of error: APIError?) -> Int? {
        guard case .server(let server) = error else { return nil }
        return server.httpStatus
    }

    /// Düz renkli JPEG.
    static func image(width: Int, height: Int) throws -> Data {
        let context = try #require(
            CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(CGColor(red: 0.2, green: 0.6, blue: 0.3, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())
        let data = NSMutableData()
        let destination = try #require(
            CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }
}
#endif
