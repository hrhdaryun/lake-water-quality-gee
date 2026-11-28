# Methods and limitations

## Indices (surface reflectance, 0-1)

| Index | Formula | Use | Reference |
|---|---|---|---|
| NDWI | (Green - NIR) / (Green + NIR) | open-water mapping | McFeeters (1996) |
| MNDWI | (Green - SWIR1) / (Green + SWIR1) | water mask, less affected by built-up areas | Xu (2006) |
| NDCI | (RedEdge1 - Red) / (RedEdge1 + Red) | chlorophyll-a proxy in productive and turbid water | Mishra and Mishra (2012) |
| NDTI | (Red - Green) / (Red + Green) | turbidity proxy | Lacaux et al. (2007) |

Band mapping: Sentinel-2 uses B3, B4, B5, B8, B11; Landsat 8/9 uses SR_B3, SR_B4, SR_B5, SR_B6.
Landsat has no red-edge band, so NDCI is Sentinel-2 only.

## Pre-processing

* Sentinel-2: `COPERNICUS/S2_SR_HARMONIZED`, scene cloud filter, pixel mask from the
  scene classification layer (cloud shadow, medium and high probability cloud, cirrus, snow),
  reflectance = DN / 10000.
* Landsat 8/9: Collection 2 Level 2, pixel mask from `QA_PIXEL` (dilated cloud, cirrus, cloud,
  cloud shadow, snow), reflectance = DN x 0.0000275 - 0.2.
* Water pixels: MNDWI above a threshold (default 0), inside the lake polygon shrunk by a shoreline
  buffer to reduce mixed pixels.

## From indices to water-quality variables

The indices are proxies. A numeric chlorophyll-a, turbidity or Secchi depth needs a
calibration with in-situ measurements taken close to the overpass date. `lwq_calibrate()` fits
a simple regression and reports R2 and RMSE; validate it on data that were not used for fitting.
Calibrations are specific to a lake, sensor and optical regime and should not be transferred
without checking.

## Trophic state

Carlson (1977) indices from Secchi depth, chlorophyll-a or total phosphorus, with classes
below 40 oligotrophic, 40 to below 50 mesotrophic, 50 to below 70 eutrophic, 70 and above
hypereutrophic.

## Trend analysis

`lwq_mann_kendall()` implements the Mann-Kendall test (tie-corrected variance, normal
approximation) and the Theil-Sen slope. Aggregate scenes to monthly values first
(`lwq_monthly_summary()`): irregular sampling and seasonality otherwise dominate the result.
Serial correlation is not corrected for.

## Known limitations

* Optically complex, shallow or very small lakes may be poorly represented at 20-30 m.
* Atmospheric correction errors, sun glint, floating vegetation and bottom reflectance affect
  the indices.
* Cloud and shadow masks are imperfect; use the quality flags and inspect outliers.
* Earth Engine requires a registered account and project; the `rgee` function also needs a
  working Python `earthengine-api` installation.
