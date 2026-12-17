
# Setup ----
true <- c("cont", "cont", "disease", "disease", "cont", "cont", "disease",
          "cont", "disease", "disease", "disease", "disease", "disease",
          "disease", "cont", "disease", "disease", "cont", "cont", "cont")

pred <- c(0.700711545301601, 0.956837461562827, 0.213352001970634,
          0.661061500199139, 0.923318882007152, 0.795719761401415,
          0.0712125543504953, 0.389407767681405, 0.406451216200367,
          0.659355078125373, 0.423347146715969, 0.320984446210787,
          0.197730733314529, 0.163170094368979, 0.523311075055972,
          0.913478652015328, 0.206772719044238, 0.814283016137779,
          0.0201671982649714, 0.924804413458332)

auc <- calc_boot_auc(true, pred, "disease", 1000, r_seed = 100)


# Testing ----
test_that("the shape and dimensions are returned correctly", {
  expect_named(auc, c("auc", "lower.limit", "upper.limit"))
  expect_type(auc, "list")
  expect_length(auc, 3L)
})

test_that("the values are correct for `r_seed` provided", {
  expect_equal(auc, list(auc = 0.222222222222222,
                         lower.limit = 0.0208175505050505,
                         upper.limit = 0.48))
})

test_that("the values are correct for `r_seed` different r_seed", {
  auc <- calc_boot_auc(true, pred, "disease", 1000, r_seed = 10)
  expect_equal(auc, list(auc = 0.222222222222222,
                         lower.limit = 0.0301406926406926,
                         upper.limit = 0.505654761904762))
})

test_that("a bootstrap sample with 1 class is dropped, with a warning", {
  # 3 samples: some resamples have only 1 class
  #   this stopped with "`pos_class` must be in `truth`."
  expect_warning(
    res <- calc_boot_auc(c("a", "b", "a"), c(0.2, 0.8, 0.4), "b",
                         nboot = 200, r_seed = 1),
    "bootstrap samples that had only 1 class"
  )
  expect_equal(res$auc, 1)
  expect_false(anyNA(unlist(res)))
  expect_gte(res$lower.limit, 0)
  expect_lte(res$upper.limit, 1)
})

test_that("`nboot` is checked", {
  for ( bad in list(0, -1, 2.5, NA_real_, c(10, 20), "10") ) {
    expect_error(calc_boot_auc(true, pred, "disease", nboot = bad),
                 "`nboot` must be a single whole number >= 1.", fixed = TRUE)
  }
})

test_that("a seed gives reproducible bootstrap limits", {
  a <- calc_boot_auc(true, pred, "disease", 100, r_seed = 7)
  b <- calc_boot_auc(true, pred, "disease", 100, r_seed = 7)
  expect_equal(a, b)
  # the limits bracket the estimate (or at least, are ordered)
  expect_lte(a$lower.limit, a$upper.limit)
})
