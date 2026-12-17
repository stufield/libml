
# Setup ----
n <- 20
df <- withr::with_seed(22,
  data.frame(stringsAsFactors = FALSE,
             true = sample(c("control", "disease"), n, replace = TRUE),
             pred = runif(n)
             )
)


# Testing ----
test_that("`calc_emp_auc()` generates expected output", {
  expect_equal(calc_emp_auc(df$true, df$pred, "disease"), 0.47252747252747)
  auc <- calc_emp_auc(df$true, df$pred, "disease", TRUE)
  expect_type(auc, "list")
  expect_equal(auc$auc, 0.47252747252747)
  expect_equal(auc$lower.limit, 0.19502890465025)
  expect_equal(auc$upper.limit, 0.75002604040469)
  # pos_class typo error
  expect_error(
    calc_emp_auc(df$true, df$pred, "diseaseeee"),
    "pos_class %in% truth is not TRUE"
  )
})

test_that("`calc_emp_auc()` generates expected output with edge case", {
  x <- c(0, 1, 0, 1, 1, 1, 0)
  y <- c(0.001, 0.999, 0.001, 0.999, 0.999, 0.999, 0.001)
  expect_equal(calc_emp_auc(x, y, 1), 1)        # no warning; both 'double'
  expect_warning(a <- calc_emp_auc(x, y, 1L))   # warning tested in roc_xy()
  expect_equal(a, 1)
  expect_warning(a <- calc_emp_auc(x, y, "1"))  # warning tested in roc_xy()
  expect_equal(a, 1)
})

test_that("`calc_emp_auc()` converts factors -> character to match `pos_class` type", {
  x <- c(0, 1)
  y <- c(0.1, 0.9)
  expect_warning(calc_emp_auc(factor(x), y, "1"), NA)   # expect no warning!
})

# Ties: DeLong CI95 ----
test_that("the DeLong CI95 handles tied predictions (vs `pROC::ci.auc()`)", {
  # ties counted 0 (positives) and 1 (negatives) in the placement values
  #   the expected limits are from `pROC::ci.auc(method = "delong")`
  truth <- rep(c("a", "b"), each = 10L)
  pred  <- c(0.3, 0.4, 0.6, 0.9, 0.2, 0.9, 0.9, 0.7, 0.6, 0.1,
             0.4, 0.4, 0.9, 0.6, 1, 0.7, 0.9, 1.2, 0.6, 1)
  auc <- calc_emp_auc(truth, pred, "b", ci95 = TRUE)
  expect_equal(auc$auc, 0.705)
  expect_equal(auc$lower.limit, 0.474524754225)
  expect_equal(auc$upper.limit, 0.935475245775)
})

test_that("the DeLong CI95 is a probability", {
  # a perfect separation: AUC = 1, the limits stay in [0, 1]
  truth <- rep(c("a", "b"), each = 6L)
  pred  <- c(0.1, 0.2, 0.15, 0.3, 0.25, 0.35, 0.7, 0.8, 0.9, 0.75, 0.85, 0.95)
  auc   <- calc_emp_auc(truth, pred, "b", ci95 = TRUE)
  expect_equal(auc$auc, 1)
  expect_lte(auc$upper.limit, 1)
  expect_gte(auc$lower.limit, 0)
  # a bad separation, but still in the range
  auc <- calc_emp_auc(truth, rev(pred), "b", ci95 = TRUE)
  expect_equal(auc$auc, 0)
  expect_gte(auc$lower.limit, 0)
})
