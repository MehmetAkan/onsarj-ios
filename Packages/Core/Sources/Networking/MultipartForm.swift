import Foundation

/// `multipart/form-data` gövdesi (RFC 7578): dosya alanları sırayla eklenir. Sınır dizgesi rastgeledir; dosya
/// içeriğinde geçme olasılığı yok sayılabilir.
///
/// ```swift
/// var form = MultipartForm()
/// form.appendFile(name: "image", filename: "avatar.jpg", mimeType: "image/jpeg", data: jpeg)
/// let request = APIRequest<UserDTO>(method: .put, path: "/me/avatar", form: form)
/// ```
public struct MultipartForm: Sendable, Equatable {
    public let boundary: String
    private var parts = Data()

    public init(boundary: String = "onsarj-\(UUID().uuidString)") {
        self.boundary = boundary
    }

    /// `Content-Type` başlığının değeri.
    public var contentType: String {
        "multipart/form-data; boundary=\(boundary)"
    }

    /// Kapanış sınırıyla birlikte gövde.
    public var body: Data {
        parts + Data("--\(boundary)--\r\n".utf8)
    }

    /// Dosya alanı ekler. Ad ve dosya adı tırnak ve satır sonu içermez (çağıran sabit değer verir).
    public mutating func appendFile(name: String, filename: String, mimeType: String, data: Data) {
        let header =
            "--\(boundary)\r\n"
            + "Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(filename)\"\r\n"
            + "Content-Type: \(mimeType)\r\n\r\n"
        parts.append(Data(header.utf8))
        parts.append(data)
        parts.append(Data("\r\n".utf8))
    }
}
