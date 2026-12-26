import CoreLocation
import LocationKit
import MapEngine
import OnsarjDomain
import SwiftUI

extension HomeMapView {
    /// - Parameters:
    ///   - locationSource: Uygulama boyunca paylaşılan konum kaynağı.
    ///   - vehicleRepository: Kullanıcının araçları; araç kartı etkin aracı buradan alır.
    ///   - batteryLevelStore: Araç kartındaki batarya yüzdesinin deposu.
    ///   - stationRepository: Haritadaki şarj istasyonlarının kaynağı.
    ///   - onMenu: Sağ üstteki menü butonuna dokunulduğunda çağrılır.
    ///   - placeCategories: Yer türüyle arama (`GET /places/categories/{category}`).
    ///   - onSearchTapped: Arama alanına dokunulduğunda çağrılır; arama ayrı bir ekranda açılır.
    ///   - savedPlaces: Kayıtlı yerler; kayıtlı ev varsa kategori şeridinin başında "Ev" çipi durur.
    ///   - savedPlacesRevision: Kayıtlı yerlerin sürümü; değişince ev yeniden yüklenir.
    ///   - showsHomeShortcut: "Ev" çipi gösterilir mi; misafirde `false` (kayıtlı yerler hesaplı kullanıcıya açık).
    ///   - onSavedPlace: "Ev" çipine dokunulduğunda evin noktasıyla ("Ev" adıyla) çağrılır.
    ///   - onCategory: Kategori şeridindeki bir çipe dokunulduğunda çağrılır; uygulama katmanı aramayı
    ///     `placeRequest` ile ister (misafirde istemez).
    ///   - placeRequest: Haritada gösterilecek yer türü; her yeni istek aramayı başlatır.
    ///   - onSearchPlaceTapped: Arama sonucunun pinine dokunulduğunda, yerin noktasıyla çağrılır.
    ///   - onOptions: Araç kartındaki seçenekler simgesine dokunulduğunda çağrılır; plan seçenekleri açılır.
    ///   - onSavedPlans: Arama alanının yanındaki "Kayıtlı planlar" butonuna dokunulduğunda çağrılır.
    ///   - onNearbyChargers: Şimşek butonuna dokunulduğunda, kullanıcının konumu ve harita merkeziyle çağrılır.
    ///   - onSwitchVehicle: Araç kartında araç adına dokunulduğunda çağrılır.
    ///   - onAddVehicle: Araç yokken kartta "Araç ekle"ye dokunulduğunda çağrılır.
    ///   - onPlaceTapped: Haritadaki bir yer simgesine (hastane, müze, AVM…) dokunulduğunda, yerin adı ve
    ///     koordinatıyla çağrılır. İstasyon pinleri önceliklidir.
    ///   - selectedStation: Haritada seçili istasyon. Pine dokununca yazılır, boş haritaya dokununca `nil` olur;
    ///     dışarıdan `nil` yapılınca pin seçimi kalkar. Dışarıdan verilen istasyon haritada yüklü olmasa da
    ///     harita ona gider.
    ///   - presentedSheetTop: Haritanın üstünde açık sayfanın (istasyon detayı ve listesi orta kademede, Hedefler)
    ///     üst kenarı, global koordinatta. Verilirse seçili pin bu kenarın üstünde kalan alanın ortasına getirilir
    ///     ve rota bu kenarın üstüne sığdırılır; `nil` ise ana sayfanın alt sayfasına göre.
    ///   - hidesSheet: Ana sayfanın alt sayfası (yüzen butonlarıyla) aşağı kayıp gizlenir; üstte başka bir sayfa
    ///     açıkken (Hedefler) iki sayfa üst üste görünmesin diye. Kapanan alt şerit yalnızca üstteki sayfadır.
    ///   - routePreview: Haritada önizlenen rota (Hedefler açıkken); `nil` ise rota çizilmez.
    ///   - vehicleRevision: Araç verisinin sürümü. Değiştiğinde (ör. araç ayarları kapandığında) kart
    ///     aracı yeniden yükler; araç silindiyse "Araç ekle" haline geçer.
    ///   - mapStyle: Haritanın stili; değişince harita anında geçer, istasyonlar ve rota korunur.
    public init(
        locationSource: any LocationSource,
        vehicleRepository: any VehicleRepository,
        batteryLevelStore: any BatteryLevelStoring,
        stationRepository: any StationRepository,
        placeCategories: any PlaceCategorySearching,
        savedPlaces: any SavedPlaces,
        savedPlacesRevision: Int,
        showsHomeShortcut: Bool,
        onMenu: @escaping () -> Void,
        onSearchTapped: @escaping () -> Void,
        onSavedPlace: @escaping (RoutePoint) -> Void,
        onCategory: @escaping (PlaceCategory) -> Void,
        placeRequest: HomePlaceRequest?,
        onSearchPlaceTapped: @escaping (RoutePoint) -> Void,
        onOptions: @escaping () -> Void,
        onSavedPlans: @escaping () -> Void,
        onNearbyChargers: @escaping (NearbyStationsOrigin) -> Void,
        onSwitchVehicle: @escaping () -> Void,
        onAddVehicle: @escaping () -> Void,
        onPlaceTapped: @escaping (RoutePoint) -> Void,
        selectedStation: Binding<Station?>,
        presentedSheetTop: CGFloat?,
        hidesSheet: Bool,
        routePreview: MapRoutePreview?,
        vehicleRevision: Int,
        mapStyle: MapStyle
    ) {
        self.init(
            model: HomeMapModel(locationSource: locationSource, stationRepository: stationRepository),
            vehicleCard: VehicleCardModel(repository: vehicleRepository, batteryStore: batteryLevelStore),
            homeShortcut: HomeShortcutModel(savedPlaces: savedPlaces),
            placeSearch: HomePlaceSearch(source: placeCategories),
            savedPlacesRevision: savedPlacesRevision,
            showsHomeShortcut: showsHomeShortcut,
            onMenu: onMenu,
            onSearchTapped: onSearchTapped,
            onSavedPlace: onSavedPlace,
            onCategory: onCategory,
            placeRequest: placeRequest,
            onSearchPlaceTapped: onSearchPlaceTapped,
            onOptions: onOptions,
            onSavedPlans: onSavedPlans,
            onNearbyChargers: onNearbyChargers,
            onSwitchVehicle: onSwitchVehicle,
            onAddVehicle: onAddVehicle,
            onPlaceTapped: onPlaceTapped,
            selectedStation: selectedStation,
            presentedSheetTop: presentedSheetTop,
            hidesSheet: hidesSheet,
            routePreview: routePreview,
            vehicleRevision: vehicleRevision,
            mapStyle: mapStyle
        )
    }
}
