test_that("the example export is cleaned and sorted", {
  ex <- lwq_example()
  expect_equal(nrow(ex), 186)
  expect_s3_class(ex$date, "Date")
  expect_false(is.unsorted(ex$date))
  expect_false(any(c("system:index", ".geo") %in% names(ex)))
  expect_true(all(c("NDWI", "MNDWI", "NDTI", "NDCI", "n_pixels") %in% names(ex)))
})

test_that("missing files and missing date columns are reported", {
  expect_error(lwq_read_gee_csv("does-not-exist.csv"), "not found")
  tmp <- tempfile(fileext = ".csv")
  utils::write.csv(data.frame(a = 1), tmp, row.names = FALSE)
  expect_error(lwq_read_gee_csv(tmp), "date")
})

test_that("Earth Engine properties are tidied, with NA for missing values", {
  props <- list(
    list(date = "2023-02-01", sensor = "S2", NDWI_median = 0.5, NDWI_count = 100, NDCI_median = 0.1),
    list(date = "2023-01-01", sensor = "S2", NDWI_median = 0.6, NDWI_count = 80)
  )
  res <- lwq_tidy_gee_properties(props, c("NDWI", "NDCI"))
  expect_equal(res$date, as.Date(c("2023-01-01", "2023-02-01")))
  expect_equal(res$NDWI, c(0.6, 0.5))
  expect_equal(res$n_pixels, c(80, 100))
  expect_true(is.na(res$NDCI[1]))
  expect_equal(nrow(lwq_tidy_gee_properties(list(), "NDWI")), 0)
})

test_that("the time-series plot runs on the example data", {
  ex <- lwq_qc_timeseries(lwq_example(), "NDCI")
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_error(lwq_plot_timeseries(ex, "NDCI", flag_col = "outlier_NDCI"), NA)
})

test_that("outliers injected into the example are detected", {
  ex <- lwq_qc_timeseries(lwq_example(), "NDCI")
  expect_gte(sum(ex$outlier_NDCI), 2)
})
