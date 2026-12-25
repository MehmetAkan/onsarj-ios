/// Haritanın üstündeki Mapbox öğelerinin (logo, bilgi butonu, ölçek çubuğu, pusula) düzeni.
public enum MapOrnaments: Sendable, Equatable {
    /// Telefon ekranı: tüm öğeler; yerleri `MapControlsLayout` ile verilir.
    case standard
    /// Araç ekranı (CarPlay): Apple'ın kuralı taban görünümde haritadan başka arayüz öğesine izin vermez. Ölçek
    /// çubuğu ve pusula gizlenir; logo ve bilgi butonu kaldırılmaz (CLAUDE.md bölüm 7), ikisi sol altta yan yana
    /// durur. Sağ kenar aracın harita düğmelerine kalır.
    case mapOnly
}
