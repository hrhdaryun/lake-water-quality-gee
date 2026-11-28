test_that("an exact linear relation is recovered", {
  index <- seq(0.05, 0.5, length.out = 12)
  cal <- lwq_calibrate(index, 2 + 30 * index)
  expect_s3_class(cal, "lwq_calibration")
  expect_equal(unname(stats::coef(cal$model)), c(2, 30))
  expect_equal(cal$r2, 1)
  expect_equal(lwq_predict(cal, 0.3), 11)
  expect_output(print(cal), "R2")
})

test_that("log-scale calibration back-transforms predictions", {
  index <- seq(0.05, 0.5, length.out = 12)
  cal <- lwq_calibrate(index, exp(1 + 4 * index), log_response = TRUE)
  expect_equal(lwq_predict(cal, 0.25), exp(2))
})

test_that("calibration validates its input", {
  expect_error(lwq_calibrate(1:3, 1:4))
  expect_error(lwq_calibrate(c(1, 2), c(1, 2)), "3 complete")
  expect_error(lwq_calibrate(rep(1, 12), 1:12), "variation")
  expect_error(lwq_calibrate(1:12, c(-1, 1:11), log_response = TRUE), "positive")
  expect_warning(lwq_calibrate(1:5, c(2, 4, 5, 8, 9)), "Fewer than 10")
})

test_that("lwq_predict needs a calibration object", {
  expect_error(lwq_predict(list(), 1))
})
