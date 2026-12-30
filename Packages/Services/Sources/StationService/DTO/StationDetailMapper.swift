import Foundation
import OnsarjDomain
import StationDTO

/// İstasyon detayını (`StationDetailDTO`) Domain modeline eşler.
///
/// Özet alanları `StationSummaryMapper` kurallarıyla eşlenir. Detay alanlarında eksik veya geçersiz değer hata
/// değildir, ilgili satır gizlenir: boş adres, bilinmeyen erişim, geçersiz tarih, 1–5 dışındaki kendi puanı, oyu
/// olmayan puan özeti. Ünitelerin durumu özetteki gibi eşlenir; tanınmayan konnektör türü atlanır, ünite yine sayılır.
/// Backend'in vermediği bölümler (çalışma saatleri, tarifeler, olanaklar) `nil` kalır. Son bildirimlerde tanınmayan
/// tür atlanır; tarihi geçersiz ya da hiç türü kalmayan özet gösterilmez.
enum StationDetailMapper {
    static func detail(from dto: StationDetailDTO, acceptsFileLogoURLs: Bool) throws -> StationDetail {
        let station = try StationSummaryMapper.station(
            from: dto.summary, at: 0, acceptsFileLogoURLs: acceptsFileLogoURLs)
        return StationDetail(
            station: station,
            address: StationSummaryMapper.nonEmpty(dto.address),
            city: StationSummaryMapper.nonEmpty(dto.city),
            access: access(from: dto.accessType),
            operatorName: StationSummaryMapper.nonEmpty(dto.operatorName),
            greenEnergy: dto.greenEnergy,
            maxPowerKw: StationSummaryMapper.power(dto.summary.maxPowerKw),
            units: (dto.evses ?? []).map(unit),
            rating: rating(from: dto.rating),
            myRating: dto.myRating.flatMap { (1...5).contains($0) ? $0 : nil },
            isFavorite: dto.isFavorite ?? false,
            attribution: StationSummaryMapper.nonEmpty(dto.attribution),
            lastVerifiedAt: date(dto.lastVerifiedAt),
            lastSuccessfulChargeAt: date(dto.lastSuccessfulChargeAt),
            lastChargedAt: date(dto.lastChargedAt),
            recentReports: recentReports(from: dto.recentReports)
        )
    }

    static func recentReports(from dto: RecentReportsDTO?) -> RecentStationReports? {
        let kinds = (dto?.kinds ?? []).compactMap(StationReportKind.init(rawValue:))
        guard let dto, let last = date(dto.lastReportedAt), !kinds.isEmpty, let count = dto.count7d, count > 0 else {
            return nil
        }
        return RecentStationReports(
            lastReportedAt: last, kinds: kinds, reporterCount: count, resolvedAt: date(dto.resolvedAt))
    }

    static func access(from value: String?) -> StationAccess {
        switch value {
        case "public": .public
        case "restricted": .restricted
        default: .unknown
        }
    }

    private static func unit(from dto: EvseDTO) -> StationUnit {
        StationUnit(
            availability: StationSummaryMapper.availability(from: dto.status),
            connectors: (dto.connectors ?? [])
                .compactMap { connector in
                    connector.connectorType.flatMap(ConnectorType.init(rawValue:))
                        .map { type in
                            StationUnit.Connector(
                                type: type, maxPowerKw: StationSummaryMapper.power(connector.maxPowerKw))
                        }
                })
    }

    /// Oyu olmayan ya da ortalaması 1–5 dışında olan özet gösterilmez.
    static func rating(from dto: RatingSummaryDTO?) -> RatingSummary? {
        guard let average = dto?.average, let count = dto?.count, count > 0, (1...5).contains(average) else {
            return nil
        }
        return RatingSummary(average: average, count: count)
    }

    /// RFC 3339; kesirli ve kesirsiz saniye. Geçersizse `nil`.
    static func date(_ text: String?) -> Date? {
        guard let text else { return nil }
        return (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text))
            ?? (try? Date.ISO8601FormatStyle().parse(text))
    }
}
