
# Setup ----
train <- head(tr_iris, -3L)
test  <- tibble::as_tibble(tail(tr_iris, 3L))
lr    <- fit_logistic(train)
feats <- c("Sepal.Length", "Sepal.Width", "Petal.Length", "Petal.Width")

# Testing ----
test_that("`select_features()` returns the model features", {
  sel <- select_features(lr, test)
  expect_s3_class(sel, "tbl_df")
  expect_named(sel, feats)
  expect_equal(nrow(sel), 3L)
  # more columns in the data, in another order: the order of the model
  shuffled <- test[, c("Species", rev(feats))]
  expect_named(select_features(lr, shuffled), feats)
  # a data frame stays a data frame
  expect_s3_class(select_features(lr, data.frame(test)), "data.frame")
  expect_false(inherits(select_features(lr, data.frame(test)), "tbl_df"))
})

test_that("`select_features()` errors if a model feature is missing", {
  # the fallback for transformed terms dropped the missing feature
  #   silently, so the documented error was not thrown
  expect_error(
    select_features(lr, test[, -2L]),
    "There are missing model features in data set."
  )
  expect_error(select_features(lr, test[, -2L]), "Sepal.Width")
  expect_error(select_features(lr, test[, c("Species", "Sepal.Length")]),
               "Missing: 'Sepal.Width', 'Petal.Length', 'Petal.Width'")
})

test_that("`select_features()` maps a transformed term to its column", {
  df <- data.frame(tr_iris)
  df$Sepal.Length <- log10(df$Sepal.Length)
  lm_log <- stats::lm(Petal.Width ~ log10(Sepal.Length) + Sepal.Width,
                      data = data.frame(tr_iris))
  expect_equal(get_model_features(lm_log),
               c("log10(Sepal.Length)", "Sepal.Width"))
  sel <- select_features(lm_log, data.frame(tr_iris))
  expect_named(sel, c("Sepal.Length", "Sepal.Width"))
  # no column inside the term `log10(Sepal.Length)`
  expect_error(select_features(lm_log, data.frame(tr_iris)[, -1L]),
               "log10\\(Sepal.Length\\)")
})

test_that("`select_features()` ignores the grouping of a grouped data frame", {
  grp <- dplyr::group_by(test, Species)
  expect_no_warning(sel <- select_features(lr, grp))
  expect_false(dplyr::is_grouped_df(sel))
  expect_s3_class(sel, "tbl_df")
  grp_df <- structure(data.frame(test), class = c("grouped_df", "data.frame"))
  expect_s3_class(select_features(lr, grp_df), "data.frame")
})

test_that("`select_features()` works for the other model types", {
  gb <- withr::with_seed(1, fit_gbm(Species ~ ., data = train,
                                      distribution = "bernoulli"))
  nb <- fit_nb(Species ~ ., data = train)
  sm <- e1071::svm(Species ~ ., data = train, probability = TRUE)
  for ( m in list(gb, nb, sm) ) {
    expect_named(select_features(m, test), feats)
  }
})
