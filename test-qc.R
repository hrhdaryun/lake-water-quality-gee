test_that("outliers are flagged with the modified z-score", {
  flags <- lwq_flag_outliers(c(1, 2, 3, 4, 5, 100))
  expect_equal(flags, c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE))
  expect_equal(lwq_flag_outliers(rep(5, 4)), rep(FALSE, 4))
})

test_that("qc adds flags without dropping rows", {
  df <- data.frame(NDCI = c(1, 2, 3, 4, 5, 100), n_pixels = c(500, 20, 500, 500, NA, 500))
  res <- lwq_qc_timeseries(df, "NDCI", min_pixels = 100)
  expect_equal(nrow(res), 6)
  expect_equal(res$outlier_NDCI[6], TRUE)
  expect_equal(res$low_pixels, c(FALSE, TRUE, FALSE, FALSE, TRUE, FALSE))
  expect_error(lwq_qc_timeseries(df, "missing"), "not found")
  expect_error(lwq_qc_timeseries(df["NDCI"], "NDCI", min_pixels = 10), "n_pixels")
})
