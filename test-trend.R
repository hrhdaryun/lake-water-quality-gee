test_that("Mann-Kendall on a perfect increasing series", {
  res <- lwq_mann_kendall(1:10)
  expect_equal(res$s, 45)
  expect_equal(res$z, 44 / sqrt(125))
  expect_equal(res$tau, 1)
  expect_equal(res$sen_slope, 1)
  expect_lt(res$p_value, 0.001)
  expect_equal(res$trend, "increasing")
  expect_output(print(res), "Theil-Sen")
})

test_that("decreasing series and slope scaling with t", {
  res <- lwq_mann_kendall(seq(10, 1), t = seq(2000, 2009))
  expect_equal(res$s, -45)
  expect_equal(res$sen_slope, -1)
  expect_equal(res$trend, "decreasing")
})

test_that("constant series has no trend", {
  res <- lwq_mann_kendall(rep(3, 8))
  expect_equal(res$z, 0)
  expect_equal(res$p_value, 1)
  expect_equal(res$sen_slope, 0)
  expect_equal(res$trend, "no significant trend")
})

test_that("Date input gives a slope per year", {
  t <- as.Date("2020-01-01") + round(365.25 * 0:9)
  res <- lwq_mann_kendall(2 * (0:9), t = t)
  expect_equal(res$sen_slope, 2, tolerance = 1e-2)
})

test_that("input is validated", {
  expect_error(lwq_mann_kendall(1:3))
  expect_error(lwq_mann_kendall(1:5, t = 1:4))
})

test_that("monthly summary aggregates by calendar month", {
  df <- data.frame(date = as.Date(c("2023-01-03", "2023-01-20", "2023-02-05", "2023-02-06", "2023-02-07")),
                   v = c(1, 3, 10, 20, 60))
  res <- lwq_monthly_summary(df, "v")
  expect_equal(res$month, as.Date(c("2023-01-01", "2023-02-01")))
  expect_equal(res$value, c(2, 20))
  expect_equal(res$n, c(2L, 3L))
})
