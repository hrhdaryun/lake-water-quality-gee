#' Plot an index time series
#'
#' Scene values as points (flagged values in red) with the monthly median as a
#' line.
#'
#' @param df Data frame with a date column and a value column.
#' @param value_col Name of the value column.
#' @param date_col Name of the date column.
#' @param flag_col Optional name of a logical column marking flagged values.
#' @param ... Passed to [graphics::plot()].
#' @return `NULL`, invisibly.
#' @export
lwq_plot_timeseries <- function(df, value_col, date_col = "date", flag_col = NULL, ...) {
  if (!is.data.frame(df) || !all(c(value_col, date_col) %in% names(df))) {
    stop("`df` must contain the date and value columns.", call. = FALSE)
  }
  d <- as.Date(df[[date_col]])
  v <- df[[value_col]]
  flagged <- if (is.null(flag_col)) rep(FALSE, length(v)) else isTRUE_vec(df[[flag_col]])
  graphics::plot(d, v, pch = 16, col = ifelse(flagged, "red", "grey40"),
                 xlab = "Date", ylab = value_col, ...)
  monthly <- lwq_monthly_summary(df[!flagged, , drop = FALSE], value_col, date_col)
  graphics::lines(monthly$month, monthly$value, col = "steelblue", lwd = 2)
  graphics::legend("topleft", legend = c("Scene value", "Flagged", "Monthly median"),
                   col = c("grey40", "red", "steelblue"), pch = c(16, 16, NA),
                   lty = c(NA, NA, 1), bty = "n", cex = 0.8)
  invisible(NULL)
}

isTRUE_vec <- function(x) !is.na(x) & as.logical(x)
