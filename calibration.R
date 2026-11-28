#' Calibrate an index against in-situ measurements
#'
#' Fits a simple linear regression `insitu ~ index`, optionally on the natural
#' log of the in-situ values (useful for chlorophyll-a, which is right-skewed).
#' Pairs with a missing value are dropped.
#'
#' @param index Satellite index values at the match-up dates.
#' @param insitu In-situ values (for example chlorophyll-a in ug/L).
#' @param log_response If `TRUE`, regress `log(insitu)`; predictions are
#'   back-transformed with `exp()` (which is slightly biased low).
#' @return An object of class `lwq_calibration` with elements `model`
#'   (the [stats::lm()] fit), `n`, `r2`, `rmse` (on the fitted scale) and
#'   `log_response`.
#' @details Use match-ups close in time to the satellite overpass and validate
#'   the calibration on data not used for fitting. With fewer than 10 pairs a
#'   warning is issued.
#' @examples
#' index <- seq(0.05, 0.5, length.out = 12)
#' chl <- 2 + 30 * index
#' cal <- lwq_calibrate(index, chl)
#' lwq_predict(cal, 0.3)
#' @export
lwq_calibrate <- function(index, insitu, log_response = FALSE) {
  if (!is.numeric(index) || !is.numeric(insitu) || length(index) != length(insitu)) {
    stop("`index` and `insitu` must be numeric vectors of the same length.", call. = FALSE)
  }
  keep <- !is.na(index) & !is.na(insitu)
  x <- index[keep]
  y <- insitu[keep]
  if (log_response) {
    if (any(y <= 0)) stop("`insitu` must be positive when `log_response = TRUE`.", call. = FALSE)
    y <- log(y)
  }
  n <- length(x)
  if (n < 3L) stop("At least 3 complete pairs are needed.", call. = FALSE)
  if (n < 10L) warning("Fewer than 10 pairs: the calibration is very uncertain.", call. = FALSE)
  if (stats::var(x) == 0) stop("`index` has no variation.", call. = FALSE)

  fit <- stats::lm(y ~ x, data = data.frame(x = x, y = y))
  res <- stats::residuals(fit)
  structure(
    list(model = fit, n = n, r2 = 1 - sum(res^2) / sum((y - mean(y))^2),
         rmse = sqrt(mean(res^2)), log_response = log_response),
    class = "lwq_calibration"
  )
}

#' Predict from a calibration
#'
#' @param cal Result of [lwq_calibrate()].
#' @param index New index values.
#' @return Predicted in-situ values.
#' @export
lwq_predict <- function(cal, index) {
  if (!inherits(cal, "lwq_calibration")) stop("`cal` must come from lwq_calibrate().", call. = FALSE)
  pred <- stats::predict(cal$model, newdata = data.frame(x = index))
  if (cal$log_response) exp(pred) else unname(pred)
}

#' @export
print.lwq_calibration <- function(x, ...) {
  b <- stats::coef(x$model)
  cat("Index calibration (linear", if (x$log_response) "on log scale" else "", ")\n")
  cat(sprintf("  intercept = %.4g, slope = %.4g\n", b[[1]], b[[2]]))
  cat(sprintf("  n = %d, R2 = %.3f, RMSE = %.4g\n", x$n, x$r2, x$rmse))
  invisible(x)
}
