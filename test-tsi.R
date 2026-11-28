test_that("Carlson TSI equations at reference points", {
  expect_equal(lwq_tsi_secchi(1), 60)
  expect_equal(lwq_tsi_secchi(2), 60 - 14.41 * log(2))
  expect_equal(lwq_tsi_chl(1), 30.6)
  expect_equal(lwq_tsi_tp(1), 4.15)
  expect_gt(lwq_tsi_secchi(0.5), lwq_tsi_secchi(4))
})

test_that("TSI inputs must be positive", {
  expect_error(lwq_tsi_secchi(0))
  expect_error(lwq_tsi_chl(-1))
})

test_that("trophic classes use half-open intervals", {
  expect_equal(lwq_trophic_class(c(35, 40, 45, 50, 60, 70, 75)),
               c("oligotrophic", "mesotrophic", "mesotrophic", "eutrophic",
                 "eutrophic", "hypereutrophic", "hypereutrophic"))
})
