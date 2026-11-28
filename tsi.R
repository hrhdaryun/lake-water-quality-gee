.check_positive <- function(x, name) {
  if (!is.numeric(x)) stop(sprintf("`%s` must be numeric.", name), call. = FALSE)
  if (any(x <= 0, na.rm = TRUE)) stop(sprintf("`%s` must be positive.", name), call. = FALSE)
  invisible(TRUE)
}

#' Carlson trophic state index
#'
#' * `lwq_tsi_secchi()`: TSI = 60 - 14.41 ln(SD), Secchi depth SD in metres.
#' * `lwq_tsi_chl()`: TSI = 9.81 ln(Chl) + 30.6, chlorophyll-a in ug/L.
#' * `lwq_tsi_tp()`: TSI = 14.42 ln(TP) + 4.15, total phosphorus in ug/L.
#'
#' @param secchi_m Secchi depth (m), positive.
#' @param chl_ugl Chlorophyll-a (ug/L), positive.
#' @param tp_ugl Total phosphorus (ug/L), positive.
#' @return Numeric TSI values.
#' @references Carlson, R. E. (1977). A trophic state index for lakes.
#'   *Limnology and Oceanography*, 22(2), 361-369.
#' @name carlson_tsi
#' @examples
#' lwq_tsi_secchi(2)
#' lwq_tsi_chl(10)
NULL

#' @rdname carlson_tsi
#' @export
lwq_tsi_secchi <- function(secchi_m) {
  .check_positive(secchi_m, "secchi_m")
  60 - 14.41 * log(secchi_m)
}

#' @rdname carlson_tsi
#' @export
lwq_tsi_chl <- function(chl_ugl) {
  .check_positive(chl_ugl, "chl_ugl")
  9.81 * log(chl_ugl) + 30.6
}

#' @rdname carlson_tsi
#' @export
lwq_tsi_tp <- function(tp_ugl) {
  .check_positive(tp_ugl, "tp_ugl")
  14.42 * log(tp_ugl) + 4.15
}

#' Trophic class from a Carlson TSI value
#'
#' Classes: below 40 oligotrophic, 40 to below 50 mesotrophic, 50 to below 70
#' eutrophic, 70 and above hypereutrophic.
#'
#' @param tsi Numeric TSI values.
#' @return Character vector of trophic classes.
#' @examples
#' lwq_trophic_class(c(35, 45, 60, 75))
#' @export
lwq_trophic_class <- function(tsi) {
  if (!is.numeric(tsi)) stop("`tsi` must be numeric.", call. = FALSE)
  as.character(cut(tsi, breaks = c(-Inf, 40, 50, 70, Inf), right = FALSE,
                   labels = c("oligotrophic", "mesotrophic", "eutrophic", "hypereutrophic")))
}
