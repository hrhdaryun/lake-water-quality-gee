#' Extract an index time series directly from Earth Engine (optional)
#'
#' Builds the same pipeline as the companion JavaScript module: cloud masking,
#' a water mask from MNDWI, shoreline shrinking and per-scene regional medians
#' of the water indices. Needs the 'rgee' package, a working Python
#' `earthengine-api` installation and an authenticated session
#' (`rgee::ee_Initialize()`) with access to Earth Engine.
#'
#' @param region Lake polygon: an `sf`/`sfc` object (WGS84) or an Earth Engine
#'   geometry.
#' @param start,end Date range, `"YYYY-MM-DD"` (`end` is exclusive).
#' @param sensor `"sentinel2"` or `"landsat"` (Landsat 8 and 9; no NDCI).
#' @param bands Indices to summarise. Default: NDWI, MNDWI, NDTI and, for
#'   Sentinel-2, NDCI.
#' @param scale Pixel size in metres (default 20 for Sentinel-2, 30 for Landsat).
#' @param max_cloud Maximum scene cloud cover in percent.
#' @param shore_buffer_m Metres to shrink the polygon to avoid mixed shoreline
#'   pixels (default 30 for Sentinel-2, 60 for Landsat).
#' @param mndwi_threshold MNDWI threshold above which pixels count as water.
#' @return A data frame, see [lwq_tidy_gee_properties()]. At most 5000 scenes
#'   can be returned per call; split long periods.
#' @export
lwq_gee_timeseries <- function(region, start, end, sensor = c("sentinel2", "landsat"),
                               bands = NULL, scale = NULL, max_cloud = 30,
                               shore_buffer_m = NULL, mndwi_threshold = 0) {
  sensor <- match.arg(sensor)
  if (!requireNamespace("rgee", quietly = TRUE)) {
    stop("Package 'rgee' is required for this function; see its installation guide.", call. = FALSE)
  }
  ee <- rgee::ee
  ok <- tryCatch({ ee$Number(1)$getInfo(); TRUE }, error = function(e) FALSE)
  if (!ok) stop("Earth Engine is not initialised. Run rgee::ee_Initialize() first.", call. = FALSE)

  if (is.null(bands)) {
    bands <- if (sensor == "sentinel2") c("NDWI", "MNDWI", "NDTI", "NDCI") else c("NDWI", "MNDWI", "NDTI")
  }
  if (sensor == "landsat" && "NDCI" %in% bands) stop("NDCI needs the Sentinel-2 red-edge band.", call. = FALSE)
  if (is.null(scale)) scale <- if (sensor == "sentinel2") 20 else 30
  if (is.null(shore_buffer_m)) shore_buffer_m <- if (sensor == "sentinel2") 30 else 60

  geom <- if (inherits(region, c("sf", "sfc"))) {
    if (!requireNamespace("sf", quietly = TRUE)) stop("Package 'sf' is required for sf input.", call. = FALSE)
    rgee::sf_as_ee(region)$geometry()
  } else {
    region
  }
  lake <- if (shore_buffer_m > 0) geom$buffer(-shore_buffer_m) else geom

  add_indices <- function(refl) {
    out <- refl$addBands(refl$normalizedDifference(list("green", "nir"))$rename("NDWI"))
    out <- out$addBands(refl$normalizedDifference(list("green", "swir1"))$rename("MNDWI"))
    out <- out$addBands(refl$normalizedDifference(list("red", "green"))$rename("NDTI"))
    if (sensor == "sentinel2") {
      out <- out$addBands(refl$normalizedDifference(list("rededge1", "red"))$rename("NDCI"))
    }
    out
  }

  if (sensor == "sentinel2") {
    collection <- ee$ImageCollection("COPERNICUS/S2_SR_HARMONIZED")$
      filterBounds(lake)$filterDate(start, end)$
      filter(ee$Filter$lt("CLOUDY_PIXEL_PERCENTAGE", max_cloud))
    prepare <- function(img) {
      scl <- img$select("SCL")
      clear <- scl$neq(3)$And(scl$neq(8))$And(scl$neq(9))$And(scl$neq(10))$And(scl$neq(11))
      refl <- img$select(list("B3", "B4", "B5", "B8", "B11"),
                         list("green", "red", "rededge1", "nir", "swir1"))$divide(10000)
      idx <- add_indices(refl)
      water <- idx$select("MNDWI")$gt(mndwi_threshold)
      idx$updateMask(clear$And(water))$clip(lake)$
        copyProperties(img, list("system:time_start"))$set("sensor", "S2")
    }
  } else {
    collection <- ee$ImageCollection("LANDSAT/LC08/C02/T1_L2")$
      merge(ee$ImageCollection("LANDSAT/LC09/C02/T1_L2"))$
      filterBounds(lake)$filterDate(start, end)$
      filter(ee$Filter$lt("CLOUD_COVER", max_cloud))
    prepare <- function(img) {
      qa <- img$select("QA_PIXEL")
      clear <- qa$bitwiseAnd(2)$eq(0)$And(qa$bitwiseAnd(4)$eq(0))$And(qa$bitwiseAnd(8)$eq(0))$
        And(qa$bitwiseAnd(16)$eq(0))$And(qa$bitwiseAnd(32)$eq(0))
      refl <- img$select(list("SR_B3", "SR_B4", "SR_B5", "SR_B6"),
                         list("green", "red", "nir", "swir1"))$multiply(0.0000275)$add(-0.2)
      idx <- add_indices(refl)
      water <- idx$select("MNDWI")$gt(mndwi_threshold)
      idx$updateMask(clear$And(water))$clip(lake)$
        copyProperties(img, list("system:time_start"))$set("sensor", "Landsat")
    }
  }

  reducer <- ee$Reducer$median()$combine(reducer2 = ee$Reducer$count(), sharedInputs = TRUE)
  extract <- function(img) {
    stats <- img$select(as.list(bands))$reduceRegion(
      reducer = reducer, geometry = lake, scale = scale, maxPixels = 1e9, bestEffort = TRUE)
    props <- stats$
      set("date", ee$Date(img$get("system:time_start"))$format("YYYY-MM-dd"))$
      set("sensor", img$get("sensor"))
    ee$Feature(NULL, props)
  }

  scenes <- collection$map(rgee::ee_utils_pyfunc(prepare))
  features <- scenes$map(rgee::ee_utils_pyfunc(extract))$
    filter(ee$Filter$notNull(list(paste0(bands[1], "_median"))))
  info <- features$getInfo()
  lwq_tidy_gee_properties(lapply(info$features, function(f) f$properties), bands)
}
