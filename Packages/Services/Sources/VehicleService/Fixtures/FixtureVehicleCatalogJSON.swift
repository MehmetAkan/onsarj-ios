// Debug fixture verisi (K-23, K-26): `FixtureVehicleBackend`'in katalog uç noktalarının yanıtları. JSON, K-23 ek
// notu gereği kaynak dosyası değil dizge sabitidir. Kia'dan sonraki markaların varyantları dosya boyu sınırı yüzünden
// `FixtureVehicleCatalogMoreVariantsJSON.swift`'tedir.
//
// DEĞERLER ÖRNEKTİR: teknik doğruluk iddiası yoktur. Biçim sözleşmedeki `VehicleBrand`, `VehicleModel` ve
// `VehicleVariant` şemalarıdır (`Docs/Backend/onsarj-api.json`); varyant marka ve modele `make` ve `model` adlarıyla
// bağlanır. Zoe'nun ilk varyantının adı bilerek yoktur (sözleşmede `variant` boş olabilir).
#if DEBUG
/// Katalog tablolarının gövdesini kısa tutmak için dosya düzeyinde sabit.
let fixtureVehicleCatalogJSON = """
    {
      "brands": [
        {"id": "togg", "name": "Togg", "model_count": 1},
        {"id": "byd", "name": "BYD", "model_count": 3},
        {"id": "tesla", "name": "Tesla", "model_count": 2},
        {"id": "renault", "name": "Renault", "model_count": 2},
        {"id": "hyundai", "name": "Hyundai", "model_count": 2},
        {"id": "kia", "name": "Kia", "model_count": 2},
        {"id": "volkswagen", "name": "Volkswagen", "model_count": 2},
        {"id": "bmw", "name": "BMW", "model_count": 2},
        {"id": "mercedes", "name": "Mercedes-Benz", "model_count": 2},
        {"id": "mg", "name": "MG", "model_count": 2}
      ],
      "models": [
        {"id": "t10x", "brand_id": "togg", "name": "T10X", "body_type": "suv", "variant_count": 2},
        {"id": "dolphin", "brand_id": "byd", "name": "Dolphin", "body_type": "hatchback", "variant_count": 1},
        {"id": "atto3", "brand_id": "byd", "name": "Atto 3", "body_type": "suv", "variant_count": 1},
        {"id": "seal", "brand_id": "byd", "name": "Seal", "body_type": "sedan", "variant_count": 1},
        {"id": "model3", "brand_id": "tesla", "name": "Model 3", "body_type": "sedan", "variant_count": 2},
        {"id": "modely", "brand_id": "tesla", "name": "Model Y", "body_type": "suv", "variant_count": 1},
        {"id": "megane", "brand_id": "renault", "name": "Megane E-Tech", "body_type": "hatchback", "variant_count": 1},
        {"id": "zoe", "brand_id": "renault", "name": "Zoe", "body_type": "hatchback", "variant_count": 1},
        {"id": "ioniq5", "brand_id": "hyundai", "name": "IONIQ 5", "body_type": "suv", "variant_count": 1},
        {"id": "kona", "brand_id": "hyundai", "name": "Kona Electric", "body_type": "suv", "variant_count": 1},
        {"id": "ev6", "brand_id": "kia", "name": "EV6", "body_type": "suv", "variant_count": 1},
        {"id": "niro", "brand_id": "kia", "name": "Niro EV", "body_type": "suv", "variant_count": 1},
        {"id": "id3", "brand_id": "volkswagen", "name": "ID.3", "body_type": "hatchback", "variant_count": 1},
        {"id": "id4", "brand_id": "volkswagen", "name": "ID.4", "body_type": "suv", "variant_count": 1},
        {"id": "i4", "brand_id": "bmw", "name": "i4", "body_type": "sedan", "variant_count": 1},
        {"id": "ix3", "brand_id": "bmw", "name": "iX3", "body_type": "suv", "variant_count": 1},
        {"id": "eqa", "brand_id": "mercedes", "name": "EQA", "body_type": "suv", "variant_count": 1},
        {"id": "eqe", "brand_id": "mercedes", "name": "EQE", "body_type": "sedan", "variant_count": 1},
        {"id": "mg4", "brand_id": "mg", "name": "MG4", "body_type": "hatchback", "variant_count": 1},
        {"id": "zsev", "brand_id": "mg", "name": "ZS EV", "body_type": "suv", "variant_count": 1}
      ],
      "variants": [
        {
          "id": "variant_togg_t10x_v1_rwd",
          "make": "Togg",
          "model": "T10X",
          "variant": "V1 RWD Standart Menzil",
          "model_year": 2024,
          "body_type": "suv",
          "battery_capacity_kwh": 52.4,
          "range_km": 310,
          "consumption_wh_per_km": 169,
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
          "id": "variant_togg_t10x_v2_rwd",
          "make": "Togg",
          "model": "T10X",
          "variant": "V2 RWD Uzun Menzil",
          "model_year": 2024,
          "body_type": "suv",
          "battery_capacity_kwh": 88.5,
          "range_km": 503,
          "consumption_wh_per_km": 176,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 22,
          "max_dc_power_kw": 180,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "curated",
          "attribution": null
        },
        {
          "id": "variant_byd_dolphin_standard",
          "make": "BYD",
          "model": "Dolphin",
          "variant": "Standart",
          "model_year": 2023,
          "body_type": "hatchback",
          "battery_capacity_kwh": 60.5,
          "range_km": 340,
          "consumption_wh_per_km": 178,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 88,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "openev",
          "attribution": "OpenEV Data (CDLA-Permissive-2.0)"
        },
        {
          "id": "variant_byd_atto3_comfort",
          "make": "BYD",
          "model": "Atto 3",
          "variant": "Comfort",
          "model_year": 2023,
          "body_type": "suv",
          "battery_capacity_kwh": 60.5,
          "range_km": 336,
          "consumption_wh_per_km": 180,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 88,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "openev",
          "attribution": "OpenEV Data (CDLA-Permissive-2.0)"
        },
        {
          "id": "variant_byd_seal_excellence_awd",
          "make": "BYD",
          "model": "Seal",
          "variant": "Excellence AWD",
          "model_year": 2024,
          "body_type": "sedan",
          "battery_capacity_kwh": 82.5,
          "range_km": 446,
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
          "source": "openev",
          "attribution": "OpenEV Data (CDLA-Permissive-2.0)"
        },
        {
          "id": "variant_tesla_model3_sr_rwd",
          "make": "Tesla",
          "model": "Model 3",
          "variant": "Standard Range RWD",
          "model_year": 2024,
          "body_type": "sedan",
          "battery_capacity_kwh": 57.5,
          "range_km": 411,
          "consumption_wh_per_km": 140,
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
          "id": "variant_tesla_model3_lr_awd",
          "make": "Tesla",
          "model": "Model 3",
          "variant": "Long Range AWD",
          "model_year": 2024,
          "body_type": "sedan",
          "battery_capacity_kwh": 78.1,
          "range_km": 521,
          "consumption_wh_per_km": 150,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 250,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "curated",
          "attribution": null
        },
        {
          "id": "variant_tesla_modely_rwd",
          "make": "Tesla",
          "model": "Model Y",
          "variant": "RWD",
          "model_year": 2024,
          "body_type": "suv",
          "battery_capacity_kwh": 57.5,
          "range_km": 371,
          "consumption_wh_per_km": 155,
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
          "id": "variant_renault_megane_ev60_techno",
          "make": "Renault",
          "model": "Megane E-Tech",
          "variant": "EV60 Techno",
          "model_year": 2023,
          "body_type": "hatchback",
          "battery_capacity_kwh": 60.0,
          "range_km": 373,
          "consumption_wh_per_km": 161,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 22,
          "max_dc_power_kw": 130,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "curated",
          "attribution": null
        },
        {
          "id": "variant_renault_zoe_r135",
          "make": "Renault",
          "model": "Zoe",
          "variant": null,
          "model_year": 2022,
          "body_type": "hatchback",
          "battery_capacity_kwh": 52.0,
          "range_km": 302,
          "consumption_wh_per_km": 172,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 22,
          "max_dc_power_kw": 46,
          "image_url": null,
          "data_quality": "estimated",
          "revision": 1,
          "source": "curated",
          "attribution": null
        },
        {
          "id": "variant_hyundai_ioniq5_rwd77",
          "make": "Hyundai",
          "model": "IONIQ 5",
          "variant": "77 kWh RWD",
          "model_year": 2023,
          "body_type": "suv",
          "battery_capacity_kwh": 77.4,
          "range_km": 455,
          "consumption_wh_per_km": 170,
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
          "id": "variant_hyundai_kona_kwh64",
          "make": "Hyundai",
          "model": "Kona Electric",
          "variant": "64 kWh",
          "model_year": 2023,
          "body_type": "suv",
          "battery_capacity_kwh": 64.8,
          "range_km": 421,
          "consumption_wh_per_km": 154,
          "connectors": [
            "type2",
            "ccs2"
          ],
          "max_ac_power_kw": 11,
          "max_dc_power_kw": 102,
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
