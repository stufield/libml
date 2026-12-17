
# Setup ----
# set local seed for this testing context
# so that external seeds don't interfere with
# sampling within tests for this scope
withr::local_seed(123)

true <- c("control", "control", "disease", "disease", "disease", "disease",
          "disease", "disease", "control", "control", "disease", "disease",
          "control", "disease", "control", "control", "control", "control",
          "disease", "control")

pred <- c(0.222461252938956, 0.360352846328169, 0.532661496894434,
          0.796469530789182, 0.771267712814733, 0.922611774411052,
          0.466519388137385, 0.996413280023262, 0.213919642847031,
          0.214762558462098, 0.178224225528538, 0.258298496948555,
          0.805535813327879, 0.164836287265643, 0.977408259175718,
          0.0357247716747224, 0.825505221495405, 0.0411458793096244,
          0.0530758206732571, 0.513491039630026)


# Testing ----
test_that("calc_conf traps and errors: `truth` must be character, integer, or factor", {
  n <- 10
  expect_no_error(
    calc_confusion(sample(0:1, n, replace = TRUE), runif(n), "1")
  )
  x <- sample(c("a", "b"), n, replace = TRUE)
  expect_no_error(calc_confusion(x, runif(n), "b"))
  expect_no_error(calc_confusion(factor(x), runif(n), "b"))
})

test_that("`pos_class` numeric or character when in `truth`", {
  x <- sample(0:1, 10, replace = TRUE)
  y <- runif(10)
  expect_equal(
    calc_confusion(x, y, "1"),
    calc_confusion(x, y, 1)
  )
  expect_equal(
    calc_confusion(factor(x), y, "1"),
    calc_confusion(factor(x), y, 1)
  )
})

test_that("calc_conf traps that `truth` & `predicted` must be same length", {
  expect_error(
    calc_confusion(0:1, runif(9)),
    "length(truth) == length(predicted) is not TRUE", fixed = TRUE
  )
})

test_that("calc_conf traps and errors: truth not binary", {
  true3 <- withr::with_seed(1, sample(letters[1:3L], length(true), replace = TRUE))
  expect_error(
    calc_confusion(true3, pred, "a"),
    "There do not appear to be a binary classes"
  )
})

test_that("calc_conf traps and errors: `pos_class` missing", {
  expect_error(
    calc_confusion(true, pred),
    "You must pass a `pos_class` argument specifying the event class."
  )
  # Also trips when truth is a factor
  expect_error(
    calc_confusion(factor(true), pred),
    "You must pass a `pos_class` argument specifying the event class."
  )
})

test_that("calc_conf traps and errors: `pos_class` not in `truth`", {
  expect_error(
    calc_confusion(true, pred, "event"),
    paste("Your choice of `pos_class` is not contained in `truth`.",
          "Please choose one of: 'control', 'disease'")
    )

})

test_that("calc_conf returns expected shape, dimensions, and values", {
  tbl <- calc_confusion(true, pred, "disease")
  expect_s3_class(tbl, "confusion_matrix")
  expect_s3_class(tbl, "table")
  expect_equal(dimnames(tbl), list(Truth = c("control", "disease"),
                                   Predicted = c("control", "disease")))
  expect_length(tbl, 4L)
  expect_equal(dim(tbl), c(2, 2))
  expect_equal(as.numeric(tbl), c(6L, 5L, 4L, 5L))
  # Reverse positive class = control
  tbl <- calc_confusion(true, pred, "control")   # by pos_class =
  expect_equal(as.numeric(tbl), c(5L, 6L, 5L, 4L))
})

test_that("calc_conf returns expected values at different cutoff", {
  tbl <- calc_confusion(true, pred, "disease", 0.25)
  expect_equal(as.numeric(tbl), c(5L, 3L, 5L, 7L))
  tbl <- calc_confusion(true, pred, "disease", 0.75)
  expect_equal(as.numeric(tbl), c(7L, 6L, 3L, 4L))
})

test_that("calc_conf ignores factor levels and uses `pos_class` param", {
  f1 <- factor(true, levels = c("control", "disease"))
  f2 <- factor(true, levels = c("disease", "control"))
  c1 <- calc_confusion(f1, pred, "disease")
  c2 <- calc_confusion(f2, pred, "disease")
  expect_equal(c1, c2)
  # Reverse classes
  c1 <- calc_confusion(f1, pred, "control")
  c2 <- calc_confusion(f2, pred, "control")
  expect_equal(c1, c2)
})


# Summary ----
test_that("confusion matrix S3 summary method gives expected values; cutoff = 0.75", {
  sumry <- summary(calc_confusion(true, pred, pos_class = "disease", 0.75))
  expect_type(sumry, "list")
  expect_s3_class(sumry, "summary_confusion_matrix")
  expect_named(sumry, c("confusion", "metrics", "stats"))
  expect_equal(sumry$confusion,
               calc_confusion(factor(true), pred, pos_class = "disease", 0.75))
  expect_s3_class(sumry$metrics, "tbl_df")
  expect_equal(dim(sumry$metrics), c(10L, 5L))
  expect_named(sumry$metrics, c("metric", "n", "estimate",
                                "CI95_lower", "CI95_upper"))
  expect_equal(vapply(sumry$metrics, typeof, character(1)),
               c(metric     = "character",
                 n          = "integer",
                 estimate   = "double",
                 CI95_lower = "double",
                 CI95_upper = "double"))

  x <- tibble::tibble(
    metric = c("Sensitivity",
               "Specificity",
               "PPV (Precision)",
               "NPV",
               "Accuracy",
               "Bal Accuracy",
               "Prevalence",
               "AUC",
               "Brier Score",
               "MCC"),
         n = c(10L, 10L, 7L, 13L, 20L, 20L, 20L, 20L, 20L, NA_integer_),
  estimate = c(0.4, 0.7, 0.571428571428571, 0.538461538461538, 0.55, 0.55, 0.5,
               0.57, 0.31229479451574, 0.104828483672192),
  CI95_lower = c(0.053526528057833,
                 0.375903743596594,
                 0.153109244339309,
                 0.229236975812673,
                 0.301207679383086,
                 0.301207679383086,
                 0.249954309633907,
                 0.322416883725584,
                 0.080537774567429, NA),
  CI95_upper = c(0.746473471942167,
                 1.00,
                 0.989747898517834,
                 0.847686101110404,
                 0.798792320616914,
                 0.798792320616914,
                 0.750045690366093,
                 0.817583116274416,
                 0.544051814464051, NA)
  )
  expect_equal(sumry$metrics, x)

  # Print method
  expect_snapshot_output(sumry)
})

# Missing values and numeric/logical truth ----
test_that("`calc_confusion()` errors for missing values", {
  # `NA` predictions were dropped by `table()`: the counts did not
  #   sum to `n`, and the AUC was wrong
  msg <- "`truth` and `predicted` cannot have missing values."
  expect_error(calc_confusion(true, replace(pred, 3L, NA), "disease"), msg,
               fixed = TRUE)
  expect_error(calc_confusion(replace(true, 3L, NA), pred, "disease"), msg,
               fixed = TRUE)
  expect_error(calc_confusion(true, pred, "disease", cutoff = NA),
               "`cutoff` must be a single number.", fixed = TRUE)
  expect_error(calc_confusion(true, pred, "disease", cutoff = c(0.2, 0.5)),
               "`cutoff` must be a single number.", fixed = TRUE)
})

test_that("`calc_confusion()` accepts double and logical `truth`", {
  # the error said "can easily be coerced", but these were rejected
  ref <- calc_confusion(true, pred, "disease")
  t01 <- as.numeric(true == "disease")
  tlg <- true == "disease"
  num <- calc_confusion(t01, pred, 1)
  lgl <- calc_confusion(tlg, pred, TRUE)
  expect_equal(c(num), c(ref))     # the same counts
  expect_equal(c(lgl), c(ref))
  expect_equal(attr(num, "auc"), attr(ref, "auc"))
  expect_equal(attr(lgl, "brier"), attr(ref, "brier"))
  expect_equal(summary(lgl)$metrics$estimate, summary(ref)$metrics$estimate)
  expect_error(calc_confusion(list(1, 2), c(0.1, 0.9), 1),
               "Please ensure 'truth' is a factor")
})

# Summary and print ----
test_that("the summary metrics are `NA` or `NaN` when a class is not predicted", {
  # every sample predicted negative: PPV, MCC cannot be calculated
  cm <- calc_confusion(true, pred, "disease", cutoff = 2)
  s  <- summary(cm)
  expect_s3_class(s, "summary_confusion_matrix")
  m <- s$metrics
  expect_equal(m$estimate[m$metric == "Sensitivity"], 0)
  expect_equal(m$estimate[m$metric == "Specificity"], 1)
  expect_true(is.nan(m$estimate[m$metric == "PPV (Precision)"]))
  expect_true(is.na(m$estimate[m$metric == "MCC"]))
  expect_named(m, c("metric", "n", "estimate", "CI95_lower", "CI95_upper"))
  expect_output(print(s), "Confusion Matrix Summary")
})

test_that("the confusion matrix has the positive class last, whatever the factor", {
  a <- calc_confusion(factor(true, c("control", "disease")), pred, "disease")
  b <- calc_confusion(factor(true, c("disease", "control")), pred, "disease")
  expect_equal(a, b)    # the AUC attributes differ at 1e-16
  expect_equal(c(a), c(b))
  expect_equal(dimnames(a)$Truth, c("control", "disease"))
  expect_equal(attr(a, "pos_class"), "disease")
})
