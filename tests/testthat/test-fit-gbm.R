
# Setup ----
model <- withr::with_seed(10, {
  fit_gbm(tr_iris[, -5L], y = tr_iris$Species, distribution = "bernoulli")
})

# Formula syntax
model_form <- withr::with_seed(10, {
  fit_gbm(Species ~ ., data = tr_iris, distribution = "bernoulli")
})

# Testing ----
test_that("`fit_gbm()` returns the corrrect object", {
  expect_s3_class(model, "gbm")
  expect_equal(model$initF, 0)
  expect_equal(sum(model$fit), -4.2665040880244)
  expect_equal(sum(model$train.error), 101.89579450507)
  expect_equal(sum(model$oobag.improve), -0.2973498614618)
  expect_equal(model$bag.fraction, 0.5)
  expect_equal(model$distribution, list(name = "bernoulli"))
  expect_equal(model$interaction.depth, 1)
  expect_equal(model$n.minobsinnode, 10)
  expect_equal(model$num.classes, 1)
  expect_equal(model$n.trees, 100)
  expect_equal(model$nTrain, 100)
  expect_equal(model$train.fraction, 1)
  expect_equal(model$response.name, "y")
  expect_equal(model$shrinkage, 0.1)
  expect_equal(lengths(model$var.levels, use.names = FALSE), c(11L, 11L, 11L, 11L))
  expect_equal(model$var.monotone, rep(0, 4))
  expect_true(all(model$var.names %in% names(tr_iris)))
  expect_equal(model$var.type,  rep(0, 4))
  expect_false(model$verbose)
  expect_equal(model$cv.folds, 0)
  expect_equal(unname(model$class), tr_iris$Species)
})

test_that("`fit_gbm()` formula and default methods are identical", {
  # 'y' and 'Species' will differ in calls and formulae
  skip_nms <- c("response.name", "Terms", "call", "m")
  skip <- which(names(model) %in% skip_nms)
  expect_equal(model[-skip], model_form[-skip], ignore_formula_env = TRUE)
  expect_equal(model_form$response.name, "Species")
})

test_that("a feature named `y` is not overwritten by the response", {
  d <- tr_iris[, -5L]
  names(d)[1L] <- "y"
  m <- withr::with_seed(10, {
    fit_gbm(d, y = tr_iris$Species, distribution = "bernoulli")
  })
  expect_true("y" %in% m$var.names)
  expect_length(m$var.names, 4L)
  expect_equal(m$response.name, "y_")
})

test_that("a character response is converted to a factor (formula method)", {
  df <- data.frame(tr_iris)
  df$Species <- as.character(df$Species)
  m <- withr::with_seed(10, {
    fit_gbm(Species ~ ., data = df, distribution = "bernoulli")
  })
  expect_s3_class(m$class, "factor")
  expect_equal(levels(m$class), c("setosa", "virginica"))
  expect_equal(unname(m$class), tr_iris$Species)
  # used to fail: "Non-binary classification model detected"
  pred <- calc_predictions(m, df)
  expect_equal(names(pred), c("pred_class", "prob_setosa", "prob_virginica"))
  expect_equal(nrow(pred), nrow(df))
  expect_equal(get_pos_class(m), "virginica")
})

test_that("the default method converts a non-factor `y`", {
  m <- withr::with_seed(10, {
    fit_gbm(tr_iris[, -5L], y = as.character(tr_iris$Species),
            distribution = "bernoulli")
  })
  expect_s3_class(m$class, "factor")
  expect_equal(levels(m$class), c("setosa", "virginica"))
})

test_that("the formula method needs a data frame", {
  expect_error(fit_gbm(Species ~ ., data = as.matrix(tr_iris[, -5L])),
               "handles data frames only")
})
