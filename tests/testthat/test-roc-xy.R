
# Setup ----
n  <- 6
df <- withr::with_seed(22,
        data.frame(
          true = sample(c("control", "disease"), n, replace = TRUE),
          pred = runif(n)
        ))


# Testing ----
test_that("`roc_xy()` generates expected output", {
  expect_equal(roc_xy(df$true, df$pred, "disease"),
               cbind(x = c(0, 0, 1, 1, 1, 1, 1),
                     y = c(0, 0.2, 0.2, 0.4, 0.6, 0.8, 1))
  )

  # test linear interpolation for all cases with equal prob
  expect_equal(roc_xy(df$true[1:5L], rep(0.5, 5L), "disease"),
               cbind(x = c(0, 0.2, 0.4, 0.6, 0.8, 1.0),
                     y = c(0, 0.2, 0.4, 0.6, 0.8, 1.0))
  )

  # test linear interpolation for some cases with equal prob
  # 1st  point is (1/3, 0)
  # last point is (2/3, 1)
  # dx is 1/3 over 3 pts
  # dy is 1 over 3 pts
  expect_equal(roc_xy(c("a", "d", "a", "d", "a"), c(0.4, 0.5, 0.5, 0.5, 0.6), "d"),
               cbind(x = c(0.0, 1.0 / 3.0,
                           1.0 / 3.0 + 1.0 / 9.0,
                           1.0 / 3.0 + 2.0 / 9.0,
                           1.0 / 3.0 + 3.0 / 9.0,
                           1.0),
                     y = c(0.0, 0.0, 1.0 / 3.0, 2.0 / 3.0, 3.0 / 3.0, 1.0))
  )
})

test_that("`roc_xy()` generates correct 2-sample edge case output", {
  expect_equal(
    roc_xy(c("a", "b"), c(0.1, 0.9), "b"),
    cbind(x = c(0, 0, 1), y = c(0, 1, 1))
  )
  expect_equal(
    roc_xy(c("a", "b"), c(0.2, 0.2), "b"),    # tied (unit line)
    cbind(x = c(0, 0.5, 1), y = c(0, 0.5, 1))
  )
})

test_that("`roc_xy()` doesn't matter what probs are with all ties", {
  n <- 6L   # n must be even integer
  expect_equal(
    roc_xy(rep(c("a", "b"), n / 2), rep(0.1, n), "b"),
    roc_xy(rep(c("a", "b"), each = n / 2), rep(0.3, n), "b")
  )
})

test_that("`roc_xy()` generates correct output for edge cases and ties", {
  classes <- c("disease", "disease", "control", "control")
  pred <- c(0.9, 0.9, 0.2, 0.2)   # ordered decreasing; tie within class
  expect_equal(roc_xy(classes, pred, "disease"),
               cbind(x = c(0, 0, 0, 0.5, 1),
                     y = c(0, 0.5, 1.0, 1.0, 1.0))
  )
  pred <- c(0.9, 0.5, 0.5, 0.2)   # decreasing; tie and switch class; 1/2 step
  expect_equal(roc_xy(classes, pred, "disease"),
               cbind(x = c(0, 0, 0.25, 0.5, 1),
                     y = c(0, 0.5, 0.75, 1.0, 1.0))
  )
})

test_that("`roc_xy()` trips correct errors", {
  expect_error(
    roc_xy("case", 0.1, "case"),
    "Class labels are not binary. All disease? All control? 3 or more classes?",
    fixed = TRUE
  )
  expect_error(
    roc_xy(df$true, df$pred, "diseaseeeeee"),
    "pos_class %in% truth is not TRUE",
  )
  expect_error(
    roc_xy(df$true,  df$pred[-1L], "disease"),
    "length(truth) == length(predicted) is not TRUE",
    fixed = TRUE
  )
})

test_that("`roc_xy()` trips correct warning", {
  x <- c(0, 1, 0, 1, 1, 1, 0)
  y <- c(0.001, 0.999, 0.001, 0.999, 0.999, 0.999, 0.001)
  expect_warning(
    a <- roc_xy(x, y, 1), NA     # no warning; types match (double)
  )
  expect_warning(
    b <- roc_xy(x, y, 1L),       # warning; double vs integer
    "You are passing un-matched types: truth = 'double' vs. pos_class = 'integer'"
  )
  expect_warning(
    z <- roc_xy(x, y, "1"),       # warning; double vs character
    "You are passing un-matched types: truth = 'double' vs. pos_class = 'character'"
  )

  # expect NO warning; special case; factor type matched with character type
  expect_warning(
    j <- roc_xy(factor(df$true), df$pred, "control"), NA
  )
  expect_equal(a, b)
  expect_equal(a, z)
})

test_that("`roc_xy()` more edge cases", {
  pred <- c(0.8, 0.7, 0.6, 0.5, 0.4)
  true <- c(1L, 1L, 1L, 0L, 0L) # integer
  mat  <- cbind(c(0, 0, 0, 0, 0.5, 1.0), c(0.0, 1 / 3, 2 / 3, 1.0, 1.0, 1.0))
  colnames(mat) <- c("x", "y")
  # true (integer) vs pos_class (double)
  expect_warning(x <- roc_xy(true, pred, 1.0), "integer.*double")
  expect_equal(x, mat)
  expect_warning(x <- roc_xy(true, pred, "1"), "integer.*character")
  expect_equal(x, mat)
  true <- c(1, 1, 1, 0, 0)      # double
  expect_warning(x <- roc_xy(true, pred, 1L),   # double vs integer
                 "double.*integer")
  expect_equal(x, mat)
  expect_warning(x <- roc_xy(true, pred, "1"),  # double vs character
                 "double.*character")
  expect_equal(x, mat)
  expect_warning(x <- roc_xy(true, pred, 1), NA) # no warning
  expect_equal(x, mat)
  expect_warning(x <- roc_xy(as.integer(true), pred, 1L), NA) # no warning
  expect_equal(x, mat)
})

test_that("`roc_xy()` errors for missing values", {
  # `NA` predictions sorted last and tied: a wrong curve with no message
  msg <- "`truth` and `predicted` cannot have missing values."
  expect_error(roc_xy(c("a", "b", "a", "b"), c(0.1, 0.9, NA, 0.8), "b"), msg,
               fixed = TRUE)
  expect_error(roc_xy(c("a", "b", NA, "b"), c(0.1, 0.9, 0.2, 0.8), "b"), msg,
               fixed = TRUE)
  expect_error(calc_emp_auc(c("a", "b", "a", "b"), c(0.1, 0.9, NA, 0.8), "b"),
               "cannot have missing values")
})

test_that("`roc_xy()` is a diagonal when all predictions are tied", {
  xy <- roc_xy(c("a", "b", "a", "b"), rep(0.5, 4L), "b")
  expect_equal(xy[, "x"], xy[, "y"])
  expect_equal(xy[nrow(xy), ], c(x = 1, y = 1))
  expect_equal(calc_emp_auc(c("a", "b", "a", "b"), rep(0.5, 4L), "b"), 0.5)
})

# C++ alternatives ----
test_that("the 2 `roc_xy` C++ algorithms agree, incl. ties", {
  # `roc_xy_cpp2()` is an alternative (faster) algorithm, not yet used
  for ( seed in 1:6 ) {
    withr::with_seed(seed, {
      n    <- 40L
      cl   <- sample(c("a", "b"), n, replace = TRUE)
      p    <- if ( seed %% 2 ) round(runif(n), 1) else runif(n)  # ties, or not
    })
    o <- order(p, decreasing = TRUE)
    expect_equal(roc_xy_cpp2(cl[o], p[o], "b"), roc_xy_cpp(cl[o], p[o], "b"))
  }
})

test_that("`eval_cut_cpp()` returns the counts and rates at a cutoff", {
  truth <- c("a", "a", "b", "b", "b", "a")
  pred  <- c(0.1, 0.6, 0.4, 0.8, 0.9, 0.2)
  res   <- eval_cut_cpp(truth, pred, "b", 0.5)
  expect_named(res, c("cutoff", "tp", "fn", "fp", "tn", "sensitivity",
                      "specificity", "ppv", "npv", "mcc"))
  expect_equal(res[c("tp", "fn", "fp", "tn")], c(tp = 2, fn = 1, fp = 1, tn = 2))
  expect_equal(res[["sensitivity"]], 2 / 3)
  expect_equal(res[["specificity"]], 2 / 3)
  expect_equal(res[["ppv"]], 2 / 3)
  expect_equal(res[["npv"]], 2 / 3)
  expect_equal(res[["mcc"]], ((2 * 2) - (1 * 1)) / sqrt(3 * 3 * 3 * 3))
  # a prediction equal to the cutoff is a positive
  expect_equal(eval_cut_cpp(truth, pred, "b", 0.6)[["tp"]], 2)
  # a missing cutoff has no MCC
  expect_true(is.na(eval_cut_cpp(truth, pred, "b", NA_real_)[["mcc"]]))
})
