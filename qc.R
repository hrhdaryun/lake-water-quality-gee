#' Flag outliers with the modified z-score
#'
#' Uses the median and the median absolute deviation (MAD), which are robust to
#' the outliers being searched for: `z = 0.6745 (x - median) / MAD`.
#' Values with `abs(z) > threshold` are flagged.
#'
#' @param x Numeric vector.
#' @param threshold Cut-off for the modified z-score (3.5 is the usual value).
#' @return Logical vector, `TRUE` for outliers. All `FALSE` if the MAD is zero.
#' @references Iglewicz, B. and Hoaglin, D. (1993). *How to detect and handle
#'   outliers.* ASQC Quality Press.
#' @examples
#' lwq_flag_outliers(c(1, 2, 3, 4, 5, 100))
#' @export
lwq_flag_outliers <- function(x, threshold = 3.5) {
  if (!is.numeric(x)) stop("`x` must be numeric.", call. = FALSE)
  med <- stats::median(x, na.rm = TRUE)
  mad_raw <- stats::median(abs(x - med), na.rm = TRUE)
  if (is.na(mad_raw) || mad_raw == 0) return(rep(FALSE, length(x)))
  z <- 0.6745 * (x - med) / mad_raw
  !is.na(z) & abs(z) > threshold
}

#' Quality flags for a time-series table
#'
#' Adds `outlier_<column>` flags for each value column and, optionally, a
#' `low_pixels` flag for scenes with fewer than `min_pixels` valid water pixels.
#' Rows are never removed; filter on the flags.
#'
#' @param df Data frame, for example from [lwq_read_gee_csv()].
#' @param value_cols Names of the index columns to check.
#' @param min_pixels Minimum number of valid pixels (needs an `n_pixels` column).
#' @param threshold Modified z-score cut-off.
#' @return `df` with additional logical columns.
#' @export
lwq_qc_timeseries <- function(df, value_cols, min_pixels = NULL, threshold = 3.5) {
  if (!is.data.frame(df)) stop("`df` must be a data frame.", call. = FALSE)
  absent <- setdiff(value_cols, names(df))
  if (length(absent) > 0L) {
    stop("Columns not found: ", paste(absent, collapse = ", "), call. = FALSE)
  }
  for (col in value_cols) {
    df[[paste0("outlier_", col)]] <- lwq_flag_outliers(df[[col]], threshold)
  }
  if (!is.null(min_pixels)) {
    if (!"n_pixels" %in% names(df)) stop("`df` needs an `n_pixels` column.", call. = FALSE)
    df$low_pixels <- is.na(df$n_pixels) | df$n_pixels < min_pixels
  }
  df
}
