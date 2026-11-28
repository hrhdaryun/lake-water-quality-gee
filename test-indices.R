test_that("normalised difference and the named indices follow their definitions", {
  expect_equal(lwq_nd(0.2, 0.1), 1 / 3)
  expect_equal(lwq_ndwi(0.08, 0.02), (0.08 - 0.02) / (0.08 + 0.02))
  expect_equal(lwq_mndwi(0.08, 0.01), (0.08 - 0.01) / (0.08 + 0.01))
  expect_equal(lwq_ndci(0.07, 0.05), (0.07 - 0.05) / (0.07 + 0.05))
  expect_equal(lwq_ndti(0.05, 0.08), (0.05 - 0.08) / (0.05 + 0.08))
})

test_that("zero denominators give NA and lengths are checked", {
  expect_true(is.na(lwq_nd(0, 0)))
  expect_equal(lwq_nd(c(0.2, 0.3), 0.1), c(1 / 3, 0.5))
  expect_error(lwq_nd(1:3, 1:2))
  expect_error(lwq_nd("a", 1))
})

test_that("reflectance scaling", {
  expect_equal(lwq_scale_sentinel2(850), 0.085)
  expect_equal(lwq_scale_landsat(10000), 0.075)
})
