.check_pair <- function(a, b, na, nb) {
  if (!is.numeric(a) || !is.numeric(b)) {
    stop(sprintf("`%s` and `%s` must be numeric.", na, nb), call. = FALSE)
  }
  la <- length(a)
  lb <- length(b)
  if (la != lb && la != 1L && lb != 1L) {
    stop(sprintf("`%s` and `%s` must have the same length (or one of them length 1).", na, nb),
         call. = FALSE)
  }
  invisible(TRUE)
}

#' Normalised difference
#'
#' Computes `(a - b) / (a + b)`. Where `a + b` is zero the result is `NA`.
#'
#' @param a,b Numeric vectors of the same length (or one of length 1).
#' @return Numeric vector.
#' @examples
#' lwq_nd(0.2, 0.1)
#' @export
lwq_nd <- function(a, b) {
  .check_pair(a, b, "a", "b")
  den <- a + b
  out <- (a - b) / den
  out[!is.na(den) & den == 0] <- NA_real_
  out
}

#' Spectral water indices
#'
#' All inputs are surface reflectance (0-1).
#'
#' * `lwq_ndwi()`: (Green - NIR) / (Green + NIR), McFeeters (1996).
#' * `lwq_mndwi()`: (Green - SWIR1) / (Green + SWIR1), Xu (2006).
#' * `lwq_ndci()`: (RedEdge1 - Red) / (RedEdge1 + Red), Mishra and Mishra (2012);
#'   a chlorophyll-a proxy, defined for Sentinel-2 (bands B5 and B4).
#' * `lwq_ndti()`: (Red - Green) / (Red + Green), Lacaux et al. (2007); a
#'   turbidity proxy.
#'
#' The indices are proxies. Converting them to chlorophyll-a, turbidity or
#' Secchi depth needs a calibration with in-situ data, see [lwq_calibrate()].
#'
#' @param green,red,rededge1,nir,swir1 Reflectance vectors.
#' @return Numeric vector of index values.
#' @name water_indices
#' @examples
#' lwq_ndwi(green = 0.08, nir = 0.02)
#' lwq_ndci(rededge1 = 0.07, red = 0.05)
NULL

#' @rdname water_indices
#' @export
lwq_ndwi <- function(green, nir) lwq_nd(green, nir)

#' @rdname water_indices
#' @export
lwq_mndwi <- function(green, swir1) lwq_nd(green, swir1)

#' @rdname water_indices
#' @export
lwq_ndci <- function(rededge1, red) lwq_nd(rededge1, red)

#' @rdname water_indices
#' @export
lwq_ndti <- function(red, green) lwq_nd(red, green)

#' Scale raw surface-reflectance digital numbers
#'
#' * Sentinel-2 L2A: reflectance = DN / 10000.
#' * Landsat Collection 2 Level 2: reflectance = DN x 0.0000275 - 0.2.
#'
#' @param dn Numeric vector of digital numbers.
#' @return Reflectance.
#' @name scale_reflectance
#' @examples
#' lwq_scale_sentinel2(850)
#' lwq_scale_landsat(10000)
NULL

#' @rdname scale_reflectance
#' @export
lwq_scale_sentinel2 <- function(dn) {
  if (!is.numeric(dn)) stop("`dn` must be numeric.", call. = FALSE)
  dn / 10000
}

#' @rdname scale_reflectance
#' @export
lwq_scale_landsat <- function(dn) {
  if (!is.numeric(dn)) stop("`dn` must be numeric.", call. = FALSE)
  dn * 0.0000275 - 0.2
}
