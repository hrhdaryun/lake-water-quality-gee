#' Read a time-series CSV exported from Earth Engine
#'
#' Reads the CSV written by `exportToDrive()` in the companion Earth Engine
#' module (or any Earth Engine table export), drops the `system:index` and
#' `.geo` helper columns, converts `date` to `Date` and sorts by date.
#'
#' @param path Path to the CSV file.
#' @return A data frame.
#' @export
lwq_read_gee_csv <- function(path) {
  if (!file.exists(path)) stop("File not found: ", path, call. = FALSE)
  df <- utils::read.csv(path, check.names = FALSE, stringsAsFactors = FALSE)
  df <- df[, !names(df) %in% c("system:index", ".geo"), drop = FALSE]
  if (!"date" %in% names(df)) stop("The file has no `date` column.", call. = FALSE)
  df$date <- as.Date(df$date)
  df[order(df$date), , drop = FALSE]
}

#' Example lake time series
#'
#' A synthetic Sentinel-2 style time series (about 3 years, irregular sampling)
#' in the layout produced by the Earth Engine module. The values are simulated
#' and do not describe a real lake.
#'
#' @return A data frame with `date`, `sensor`, `n_pixels`, `NDWI`, `MNDWI`,
#'   `NDTI` and `NDCI`.
#' @examples
#' head(lwq_example())
#' @export
lwq_example <- function() {
  path <- system.file("extdata", "example_lake_timeseries.csv", package = "lakewqgee")
  if (!nzchar(path)) stop("Example data not found; is the package installed?", call. = FALSE)
  lwq_read_gee_csv(path)
}

#' Convert Earth Engine feature properties to a data frame
#'
#' Turns a list of property lists (as returned by `getInfo()` on a
#' FeatureCollection) into a tidy data frame. Missing properties become `NA`.
#'
#' @param properties List of named lists. Each needs a `date`; `sensor` and the
#'   `<band>_median` / `<band>_count` entries are used when present.
#' @param bands Band names that were summarised.
#' @return A data frame with `date`, `sensor`, `n_pixels` (valid pixel count of
#'   the first band) and one column per band (the regional median).
#' @export
lwq_tidy_gee_properties <- function(properties, bands) {
  if (!is.list(properties)) stop("`properties` must be a list.", call. = FALSE)
  get <- function(p, key, type) {
    v <- p[[key]]
    if (is.null(v)) return(NA)
    if (type == "numeric") as.numeric(v) else as.character(v)
  }
  rows <- lapply(properties, function(p) {
    out <- list(date = get(p, "date", "character"), sensor = get(p, "sensor", "character"),
                n_pixels = get(p, paste0(bands[1], "_count"), "numeric"))
    for (b in bands) out[[b]] <- get(p, paste0(b, "_median"), "numeric")
    as.data.frame(out, stringsAsFactors = FALSE)
  })
  if (length(rows) == 0L) {
    cols <- c("date", "sensor", "n_pixels", bands)
    return(as.data.frame(stats::setNames(rep(list(logical(0)), length(cols)), cols)))
  }
  df <- do.call(rbind, rows)
  df$date <- as.Date(df$date)
  df[order(df$date), , drop = FALSE]
}
