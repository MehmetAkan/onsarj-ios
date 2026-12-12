// Debug fixture verisi (K-23, K-26): `fixtureVehicleCatalogJSON`'un devamı, Kia ve sonraki markaların varyantları
// (dosya boyu sınırı yüzünden ayrı). Biçim ve uyarılar orada.
#if DEBUG
/// Katalog tablolarının ikinci varyant parçası.
let fixtureVehicleCatalogMoreVariantsJSON = """
    {
      "variants": [
        {
          "id": "variant_kia_ev6_gtline_rwd",
          "make": "Kia",
          "model": "EV6",
          "variant": "GT-Line RWD",
          "model_year": 2023,
          "body_type": "suv",
          "battery_capacity_kwh": 77.4,
          "range_km": 469,
          "consumption_wh_per_km": 165,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 233,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "openev",
          "attribution": "OpenEV Data (CDLA-Permissive-2.0)"
        },
        {
          "id": "variant_kia_niro_kwh64",
          "make": "Kia",
          "model": "Niro EV",
          "variant": "64 kWh",
          "model_year": 2023,
          "body_type": "suv",
          "battery_capacity_kwh": 64.8,
          "range_km": 400,
          "consumption_wh_per_km": 162,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 80,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "openev",
          "attribution": "OpenEV Data (CDLA-Permissive-2.0)"
        },
        {
          "id": "variant_volkswagen_id3_pro",
          "make": "Volkswagen",
          "model": "ID.3",
          "variant": "Pro",
          "model_year": 2023,
          "body_type": "hatchback",
          "battery_capacity_kwh": 58.0,
          "range_km": 367,
          "consumption_wh_per_km": 158,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 120,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "curated",
          "attribution": null
        },
        {
          "id": "variant_volkswagen_id4_pro",
          "make": "Volkswagen",
          "model": "ID.4",
          "variant": "Pro",
          "model_year": 2023,
          "body_type": "suv",
          "battery_capacity_kwh": 77.0,
          "range_km": 443,
          "consumption_wh_per_km": 174,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 135,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "curated",
          "attribution": null
        },
        {
          "id": "variant_bmw_i4_edrive40",
          "make": "BMW",
          "model": "i4",
          "variant": "eDrive40",
          "model_year": 2023,
          "body_type": "sedan",
          "battery_capacity_kwh": 80.7,
          "range_km": 501,
          "consumption_wh_per_km": 161,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 205,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "curated",
          "attribution": null
        },
        {
          "id": "variant_bmw_ix3_msport",
          "make": "BMW",
          "model": "iX3",
          "variant": "M Sport",
          "model_year": 2023,
          "body_type": "suv",
          "battery_capacity_kwh": 74.0,
          "range_km": 400,
          "consumption_wh_per_km": 185,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 150,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "curated",
          "attribution": null
        },
        {
          "id": "variant_mercedes_eqa_250plus",
          "make": "Mercedes-Benz",
          "model": "EQA",
          "variant": "250+",
          "model_year": 2023,
          "body_type": "suv",
          "battery_capacity_kwh": 70.5,
          "range_km": 420,
          "consumption_wh_per_km": 168,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 100,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "curated",
          "attribution": null
        },
        {
          "id": "variant_mercedes_eqe_350plus",
          "make": "Mercedes-Benz",
          "model": "EQE",
          "variant": "350+",
          "model_year": 2023,
          "body_type": "sedan",
          "battery_capacity_kwh": 90.6,
          "range_km": 533,
          "consumption_wh_per_km": 170,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 170,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "curated",
          "attribution": null
        },
        {
          "id": "variant_mg_mg4_standard",
          "make": "MG",
          "model": "MG4",
          "variant": "Standard",
          "model_year": 2023,
          "body_type": "hatchback",
          "battery_capacity_kwh": 51.0,
          "range_km": 319,
          "consumption_wh_per_km": 160,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 6.6,
          "max_dc_power_kw": 117,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "openev",
          "attribution": "OpenEV Data (CDLA-Permissive-2.0)"
        },
        {
          "id": "variant_mg_zsev_long_range",
          "make": "MG",
          "model": "ZS EV",
          "variant": "Long Range",
          "model_year": 2023,
          "body_type": "suv",
          "battery_capacity_kwh": 72.6,
          "range_km": 408,
          "consumption_wh_per_km": 178,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 92,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "openev",
          "attribution": "OpenEV Data (CDLA-Permissive-2.0)"
        }
      ]
    }
    """
#endif
