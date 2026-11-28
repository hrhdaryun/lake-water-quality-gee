#' Monthly summary of a time series
#'
#' Aggregates scene-level values to one value per calendar month, which reduces
#' the effect of uneven satellite sampling before trend analysis.
#'
#' @param df Data frame with a date column and a value column.
#' @param value_col Name of the value column.
#' @param date_col Name of the date column.
#' @param fun Summary function, default [stats::median()].
#' @return A data frame with `month` (first day of the month), `value` and `n`
#'   (number of scenes used).
#' @export
lwq_monthly_summary <- function(df, value_col, date_col = "date", fun = stats::median) {
  if (!is.data.frame(df) || !all(c(value_col, date_col) %in% names(df))) {
    stop("`df` must be a data frame containing the date and value columns.", call. = FALSE)
  }
  d <- as.Date(df[[date_col]])
  v <- df[[value_col]]
  keep <- !is.na(d) & !is.na(v)
  if (!any(keep)) stop("No complete date/value pairs.", call. = FALSE)
  groups <- split(v[keep], format(d[keep], "%Y-%m-01"))
  data.frame(
    month = as.Date(names(groups)),
    value = vapply(groups, fun, numeric(1), USE.NAMES = FALSE),
    n = as.integer(lengths(groups))
  )
}

#' Mann-Kendall trend test with Theil-Sen slope
#'
#' Non-parametric monotonic trend test with tie correction and the normal
#' approximation, plus the Theil-Sen median slope. Serial correlation is not
#' corrected for, so use monthly or seasonal aggregates rather than raw
#' scenes.
#'
#' @param x Numeric vector of observations.
#' @param t Times of the observations (numeric or Date). Dates are converted to
#'   years so the slope is per year. Defaults to the observation index.
#' @param alpha Significance level used for the `trend` label.
#' @return An object of class `lwq_trend` with `n`, `s`, `z`, `p_value`, `tau`
#'   (S divided by the number of pairs), `sen_slope` and `trend`.
#' @references Mann (1945); Kendall (1975); Sen (1968).
#' @examples
#' lwq_mann_kendall(c(1, 2, 2, 4, 5, 7, 8, 9))
#' @export
lwq_mann_kendall <- function(x, t = seq_along(x), alpha = 0.05) {
  if (!is.numeric(x) || length(x) != length(t)) {
    stop("`x` must be numeric and `t` must have the same length.", call. = FALSE)
  }
  if (inherits(t, "Date")) t <- as.numeric(t) / 365.25
  keep <- !is.na(x) & !is.na(t)
  x <- x[keep]
  t <- t[keep]
  n <- length(x)
  if (n < 4L) stop("At least 4 non-missing observations are needed.", call. = FALSE)
  if (n > 2000L) stop("Too many observations; aggregate first, e.g. with lwq_monthly_summary().",
                      call. = FALSE)
  o <- order(t)
  x <- x[o]
  t <- t[o]

  low <- lower.tri(matrix(0, n, n))
  d <- outer(x, x, "-")[low]   # later minus earlier
  dt <- outer(t, t, "-")[low]
  s <- sum(sign(d))

  ties <- as.numeric(table(x))
  var_s <- (n * (n - 1) * (2 * n + 5) - sum(ties * (ties - 1) * (2 * ties + 5))) / 18
  z <- if (var_s <= 0) 0 else if (s > 0) (s - 1) / sqrt(var_s) else if (s < 0) (s + 1) / sqrt(var_s) else 0
  p <- 2 * (1 - stats::pnorm(abs(z)))
  slopes <- d[dt != 0] / dt[dt != 0]

  trend <- if (p < alpha) (if (z > 0) "increasing" else "decreasing") else "no significant trend"
  structure(list(n = n, s = s, z = z, p_value = p, tau = s / (n * (n - 1) / 2),
                 sen_slope = stats::median(slopes), trend = trend, alpha = alpha),
            class = "lwq_trend")
}

#' @export
print.lwq_trend <- function(x, ...) {
  cat("Mann-Kendall trend test\n")
  cat(sprintf("  n = %d, S = %g, Z = %.3f, p = %.4g\n", x$n, x$s, x$z, x$p_value))
  cat(sprintf("  Theil-Sen slope = %.4g per unit of t; result at alpha = %g: %s\n",
              x$sen_slope, x$alpha, x$trend))
  invisible(x)
}
