# Data Documentation

## Sample

- **N = 127 countries**, balanced panel, **1992-2021** (T = 30 years)
- **3,810 country-year observations** in the core estimation panel
- Frequency: annual

## Variable Table

| Column | Description | Unit | Source |
|---|---|---|---|
| `country_iso3` | ISO3 country code | — | — |
| `country_name` | Country name | — | — |
| `region` | World Bank region classification | — | World Bank |
| `income_level` | World Bank income classification | — | World Bank |
| `year` | Calendar year | — | — |
| `TFP_Index` | Agricultural total factor productivity index, 2015 = 100 | Index | USDA Economic Research Service |
| `log_TFP_Index` | Log of TFP_Index | — | Derived |
| `cereal_yield_kg_ha` | Cereal production per hectare harvested | kg/ha | World Bank World Development Indicators (WDI) |
| `log_cereal_yield` | Log of cereal_yield_kg_ha | — | Derived |
| `water_stress_pct` | Freshwater withdrawal as % of available freshwater resources | Percent | WDI (mirrors FAO AQUASTAT) |
| `water_stress_pct_lag1` | One-year lag of water_stress_pct | Percent | Derived |
| `log_water_stress`, `log_water_stress_lag1` | Log transforms of the above | — | Derived |
| `avg_precip_mm`, `log_avg_precip_mm` | Average annual precipitation (climatological normal, time-invariant per country) | mm | WDI |
| `irrigated_share_composite` | Irrigated land as % of arable land, composite construction | Percent | Composite: WDI, FAOSTAT, USDA-ERS (see notes below) |
| `irrigated_share_composite_raw` | Uncapped version of the above | Percent | Same as above |
| `irrig_composite_source` | Which source filled each observation | — | Derived, for provenance tracking |
| `irrigated_share_implausible_flag` | Flags observations exceeding the theoretical maximum | Boolean | Derived |
| `fertilizer_kg_ha_arable` | Fertilizer consumption per hectare of arable land | kg/ha | WDI |
| `gdp_pc_constant2015usd` | GDP per capita, constant 2015 USD | USD | WDI |
| `log_gdp_pc` | Log of gdp_pc_constant2015usd | — | Derived |
| `rural_pop_pct` | Share of population classified as rural | Percent | WDI |
| `stale_water_stress_flag` | Flags 32 countries whose water-stress series stops updating after ~2006 | Boolean | Derived |

## Data Sources

| Source | URL | Variables | Notes |
|---|---|---|---|
| World Bank World Development Indicators | https://api.worldbank.org/v2 | Water stress, GDP per capita, rural population, cereal yield, fertilizer use, irrigated share (partial) | Irrigated-land series populated for only a minority of country-years |
| USDA Economic Research Service, International Agricultural Productivity | https://www.ers.usda.gov/data-products/international-agricultural-productivity/ | Agricultural TFP index | 2015 = 100 normalization |
| FAOSTAT, Inputs: Land Use | https://www.fao.org/faostat/en/#data/RL | Irrigated land area (fallback for composite) | Bulk download |
| FAOSTAT, Inputs: Fertilizers by Nutrient | https://www.fao.org/faostat/en/#data/RFN | Fertilizer consumption (cross-check) | Bulk download |

## Notes on Data Construction

1. **Irrigated-share composite.** The WDI irrigated-land series has low coverage, so a composite variable was constructed: WDI values are used where available, gaps are filled from a ratio derived from FAOSTAT land-use data, and remaining gaps are filled from a ratio derived from USDA-ERS accounts. The `irrig_composite_source` column tracks which source filled each observation.

2. **Implausible irrigated shares.** A small number of country-years show an irrigated share exceeding the theoretical maximum of the arable-land denominator, reflecting a documented difference in land-classification conventions between sources in a handful of intensively irrigated economies. Both a capped (`irrigated_share_composite`) and an uncapped (`irrigated_share_composite_raw`) version are retained; the capped version is used in the main specification.

3. **Stale water-stress values.** Thirty-two countries show a water-stress value that stops changing after the mid-2000s, consistent with the underlying national assessment not having been updated. These countries are retained in the full-sample estimation but excluded from the 2007-2021 sub-period window, where the lack of within-period variation would otherwise be mechanical.

4. **Precipitation.** `avg_precip_mm` is a fixed climatological normal (identical every year within a country) and is therefore excluded from the regression equation (zero within-country variance breaks the demeaned Cholesky decomposition inside PAGFL's estimation step); it is retained only for descriptive/profiling purposes.

5. **Panel balance.** The core estimation panel is balanced (127 countries x 30 years = 3,810 rows with no gaps in country-year combinations), though individual variables retain some missingness at the cell level, reflected in `estimation_panel_1992_2021.csv` directly (complete-case filtering happens in `01_packages_data.R`).
