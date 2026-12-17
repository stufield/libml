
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

# calc_auc() ----
test_that("`calc_auc()` calculates the rank AUC, always >= 0.5", {
  truth <- c("a", "a", "b", "b")
  expect_equal(calc_auc(truth, c(0.1, 0.2, 0.8, 0.9)), 1)
  expect_equal(calc_auc(truth, c(0.9, 0.8, 0.2, 0.1)), 1)  # flipped to > 0.5
  expect_equal(calc_auc(truth, c(0.1, 0.8, 0.2, 0.9)), 0.75)
  expect_equal(calc_auc(factor(truth), c(0.1, 0.8, 0.2, 0.9)), 0.75)
})

test_that("`calc_auc()` ignores unused factor levels", {
  # `table()` counts unused levels, so this was "`truth` is not binary"
  f <- factor(c("a", "a", "b", "b"), levels = c("a", "b", "c"))
  expect_equal(calc_auc(f, c(0.1, 0.2, 0.8, 0.9)), 1)
  expect_error(calc_auc(c("a", "b", "c", "a"), runif(4)), "is not binary")
})

test_that("`calc_auc()` and `calc_emp_auc()` check lengths and missing values", {
  # a short `predicted` was silently recycled: AUC 1, with no message
  msg_len <- "`truth` and `predicted` must be of equal length."
  msg_na  <- "cannot have missing values"
  truth   <- c("a", "b", "a", "b")
  for ( fn in list(calc_auc,
                   function(...) calc_emp_auc(..., pos_class = "b"),
                   function(...) calc_pepe_auc(..., pos_class = "b")) ) {
    expect_error(fn(truth, c(0.1, 0.9, 0.2)), msg_len, fixed = TRUE)
    expect_error(fn(truth, c(0.1, 0.9, NA, 0.8)), msg_na)
    expect_error(fn(replace(truth, 1L, NA), c(0.1, 0.9, 0.2, 0.8)), msg_na)
  }
})

# calc_pepe_auc() ----
test_that("`calc_pepe_auc()` equals the empirical AUC, incl. ties", {
  truth <- rep(c("a", "b"), each = 10L)
  pred  <- c(0.3, 0.4, 0.6, 0.9, 0.2, 0.9, 0.9, 0.7, 0.6, 0.1,
             0.4, 0.4, 0.9, 0.6, 1, 0.7, 0.9, 1.2, 0.6, 1)
  expect_equal(calc_pepe_auc(truth, pred, "b"), 0.705)
  expect_equal(calc_pepe_auc(truth, pred, "b"), calc_emp_auc(truth, pred, "b"))
  expect_equal(calc_pepe_auc(df$true, df$pred, "disease"),
               calc_emp_auc(df$true, df$pred, "disease"))
})

test_that("`calc_pepe_auc()` needs both classes", {
  expect_error(calc_pepe_auc(c("a", "b"), c(0.1, 0.2), "c"),
               "`pos_class` must be in `truth`.", fixed = TRUE)
  # was `NaN`, no message
  expect_error(calc_pepe_auc(c("b", "b"), c(0.1, 0.2), "b"),
               "`truth` must have a negative class.", fixed = TRUE)
})
