# lake-water-quality-gee

[![CI](https://github.com/hrhdaryun/lake-water-quality-gee/actions/workflows/ci.yml/badge.svg)](https://github.com/hrhdaryun/lake-water-quality-gee/actions/workflows/ci.yml)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

Lake water-quality indicators from satellite imagery, in two parts:

* **`gee/`**: a Google Earth Engine (JavaScript) module that builds cloud-masked,
  water-masked Sentinel-2 and Landsat 8/9 collections with NDWI, MNDWI, NDTI and NDCI, and
  extracts per-scene or monthly lake statistics.
* **`r/lakewqgee/`**: an R package that reads the exported time series and provides
  calibration against in-situ data, Carlson trophic state indices, outlier flags, monthly
  summaries, the Mann-Kendall trend test with Theil-Sen slope, and an optional `rgee`
  function to pull the series straight from Earth Engine.

The spectral indices are proxies for chlorophyll-a and turbidity; see
[docs/methods.md](docs/methods.md) for definitions, references and limitations.

## 1. Earth Engine module

Push this repository to your Earth Engine code repository (Earth Engine repositories are Git
repositories) or copy `gee/lakeWQ.js` into a script. Then, in the Code Editor:

```javascript
var lakeWQ = require('users/23hamidrh/lake-water-quality-gee:gee/lakeWQ');

var lake = ee.FeatureCollection('users/23hamidrh/my_lake').geometry();
var s2 = lakeWQ.sentinel2(lake, '2023-01-01', '2025-01-01', {maxCloudPct: 30, shoreBufferM: 30});

var ts = lakeWQ.timeSeries(s2, lake, ['NDWI', 'MNDWI', 'NDTI', 'NDCI'], 20);
lakeWQ.exportToDrive(ts, 'lake_wq_timeseries_s2');   // CSV to Google Drive
```

See [gee/examples/lake_timeseries.js](gee/examples/lake_timeseries.js) for a full example with map layers
and a chart. Main functions: `sentinel2()`, `landsat()`, `timeSeries()`, `monthlyComposites()`,
`exportToDrive()`, plus numeric helpers `nd()`, `carlsonTsiSecchi()`, `carlsonTsiChl()`,
`carlsonTsiTp()` and `trophicClass()`.

## 2. R package

```r
# install.packages("remotes")
remotes::install_github("hrhdaryun/lake-water-quality-gee", subdir = "r/lakewqgee")
```

```r
library(lakewqgee)

ts <- lwq_read_gee_csv("lake_wq_timeseries_s2.csv")      # or lwq_example()
ts <- lwq_qc_timeseries(ts, c("NDCI", "NDTI"), min_pixels = 200)

# Calibrate NDCI against in-situ chlorophyll-a (match-ups: data frame with ndci and chl_ugl)
cal <- lwq_calibrate(matchups$ndci, matchups$chl_ugl, log_response = TRUE)
ts$chl_ugl <- lwq_predict(cal, ts$NDCI)
ts$trophic <- lwq_trophic_class(lwq_tsi_chl(ts$chl_ugl))

# Trend of monthly medians (Mann-Kendall and Theil-Sen slope per year)
monthly <- lwq_monthly_summary(ts[!ts$outlier_NDCI, ], "NDCI")
lwq_mann_kendall(monthly$value, t = monthly$month)

lwq_plot_timeseries(ts, "NDCI", flag_col = "outlier_NDCI")
```

Optional direct extraction from Earth Engine (needs `rgee`, a Python `earthengine-api`
installation and `rgee::ee_Initialize()`):

```r
lake <- sf::st_read("my_lake.gpkg")
ts <- lwq_gee_timeseries(lake, "2023-01-01", "2025-01-01", sensor = "sentinel2")
```

## Development

```bash
# JavaScript helpers (Node.js 18 or newer)
cd gee && npm test

# R package
Rscript -e 'devtools::document("r/lakewqgee"); devtools::test("r/lakewqgee"); devtools::check("r/lakewqgee")'
```

The Earth Engine functions run only inside Earth Engine and are not covered by the automated
tests; the numeric helpers, the R functions and the CSV handling are.

## Limitations

Index values are proxies and need local calibration; small or optically complex lakes can be
poorly resolved; cloud masks are imperfect. Example data in the R package are simulated.
See [docs/methods.md](docs/methods.md).

## License

MIT. See [LICENSE](LICENSE).
