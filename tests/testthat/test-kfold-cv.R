
# Setup -----
args <- list(data = tr_iris, k = 3L)

# Testing -------
test_that("`kfold_cv()` generates correct output for various model types", {
  # use snapshot tests to simplify output testing and updating

  # Logistic regression
  expect_snapshot({
    args$model_type <- "lr"
    withr::with_seed(101, summary(do.call(kfold_cv, args)))
  })

  # naive Bayes
  expect_snapshot({
    args$model_type <- "nb"
    withr::with_seed(101, summary(do.call(kfold_cv, args)))
  })

  # Random Forest
  expect_snapshot({
    args$model_type <- "rf"
    withr::with_seed(101, summary(do.call(kfold_cv, args)))
  })

  # Support Vector Machines
  expect_snapshot({
    args$model_type <- "svm"
    withr::with_seed(101, summary(do.call(kfold_cv, args)))
  })

  # Boosted Regression Model
  expect_snapshot({
    args$model_type <- "gbm"
    withr::with_seed(101, summary(do.call(kfold_cv, args)))
  })

  # K-Nearest-Neighbor
  expect_snapshot({
    args$model_type <- "kknn"
    args$k_neighbors <- 5L
    withr::with_seed(101, summary(do.call(kfold_cv, args)))
  })
})

test_that("`kfold_cv()` predicts each sample once, with its fold", {
  cv <- withr::with_seed(101, kfold_cv(tr_iris, k = 4L, model_type = "nb"))
  expect_s3_class(cv, "tbl_df")
  expect_named(cv, c("truth", "predicted", "fold"))
  expect_equal(nrow(cv), nrow(tr_iris))
  expect_setequal(cv$fold, 1:4)
  expect_true(all(cv$predicted >= 0 & cv$predicted <= 1))
  expect_setequal(as.character(cv$truth), c("setosa", "virginica"))
})

test_that("`kfold_cv()` checks `data` and `k`", {
  expect_error(kfold_cv(iris, k = 3L),
               "Please pass a `tr_data` class object.", fixed = TRUE)
  # `k = 1` failed with "missing value where TRUE/FALSE needed"
  for ( bad in list(1L, 0L, -1L, 101L, NA_integer_, c(3L, 4L), "3") ) {
    expect_error(kfold_cv(tr_iris, k = bad, model_type = "nb"),
                 "Value `k =` must be in [2, 100].", fixed = TRUE)
  }
  expect_error(kfold_cv(tr_iris, k = 3L, model_type = "foo"), "should be one of")
})

test_that("`kfold_cv()` can be called with `k = n` (leave-one-out)", {
  tr <- tr_iris[c(1:20, 51:70), ]
  cv <- withr::with_seed(1, kfold_cv(tr, k = nrow(tr), model_type = "nb"))
  expect_equal(nrow(cv), nrow(tr))
  expect_equal(sort(cv$fold), seq_len(nrow(tr)))
})
