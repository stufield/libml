
# Setup ----
fit <- fit_logistic(tr_iris)   # tr_data S3 method

# Testing ----
test_that("the `fit_logistic()` formula method returns correct model", {
  expect_s3_class(fit, "glm")
  expect_named(fit,
         c("coefficients",      "residuals", "fitted.values", "effects",
           "R",                 "rank",      "qr",            "family",
           "linear.predictors", "deviance",  "aic",           "null.deviance",
           "iter",              "weights",   "prior.weights", "df.residual",
           "df.null",           "y",         "converged",     "boundary",
           "model",             "call",      "formula",       "terms",
           "data",              "offset",    "control",       "method",
           "contrasts",         "xlevels",   "classes"))
  expect_true("classes" %in% names(fit))   # this is added
  expect_named(fit$y, rownames(tr_iris))
  expect_equal(fit$data, tr_iris)
  expect_equal(fit$coefficients,
               c("(Intercept)" = -1.89320797887094,
                 Sepal.Length  = 0.52919531104304,
                   Sepal.Width = -0.58025558399033,
                  Petal.Length = 0.24041493147072,
                  Petal.Width  = -0.10747879390644))

  expect_equal(fit$classes, c("setosa", "virginica"))
  expect_equal(fit$formula, as.formula("Species ~ ."), ignore_attr = TRUE)
  expect_equal(fit$method, "glm.fit")
  expect_equal(fit$rank, 5)
  expect_equal(c(table(fit$y)), c("0" = 50, "1" = 50))
})


test_that("all `fit_logistic()` methods return identical results", {
  # pass 'tr_data'
  a <- fit_logistic(tr_iris)                             # tr_data object
  b <- fit_logistic(data.frame(tr_iris), y = "Species")  # pass string
  # pass 'tbl_df';  pass vector of class names
  # strip grouping variable 'Response'
  c <- fit_logistic(data.frame(tr_iris[, -5L]), y = tr_iris$Species)
  # pass stripped 'matrix'
  d <- fit_logistic(as.matrix(tr_iris[, -5L], rownames.force = FALSE),  # propagate rn
                    y = tr_iris$Species)
  # for below comparisons, some elements we do not check
  # .Environment attributes may differ
  # input data differs; data.frame, tr_data, matrix, etc.
  skip <- c(23, 24)  # these are formulae; differ in `Species ~ .` or `y ~ .`
  expect_equal(fit, a, ignore_formula_env = TRUE)
  expect_equal(fit, b, ignore_formula_env = TRUE, ignore_attr = TRUE)
  expect_equal(fit[-skip], c[-skip], ignore_attr = TRUE)
  expect_equal(fit[-skip], d[-skip], ignore_attr = TRUE)
})

test_that("a feature named `y` is not overwritten by the response", {
  # `x$y <- y` replaced the feature with the response, so the model
  #   was silently fit without it
  d <- data.frame(tr_iris[, -5L])
  names(d)[1L] <- "y"
  m_df  <- fit_logistic(d, y = tr_iris$Species)
  m_mat <- fit_logistic(as.matrix(d), y = tr_iris$Species)
  for ( m in list(m_df, m_mat) ) {
    expect_true("y" %in% names(coef(m)))
    expect_length(coef(m), 5L)
  }
  expect_equal(unname(coef(m_df)), unname(coef(fit)), tolerance = 1e-6)
})

test_that("the `fit_logistic()` methods check `y`", {
  d <- data.frame(tr_iris[, -5L])
  expect_error(fit_logistic(d), "Must pass `y` response if `x` is a data.frame.",
               fixed = TRUE)
  expect_error(fit_logistic(d, y = "not_a_column"),
               "Unable to determine response variable", fixed = TRUE)
  expect_error(fit_logistic(as.matrix(d)),
               "Must pass a `y` vector of true classes", fixed = TRUE)
})

test_that("the data frame method converts a non-factor `y`", {
  d <- data.frame(tr_iris[, -5L])
  m <- fit_logistic(d, y = as.character(tr_iris$Species))
  expect_equal(m$classes, c("setosa", "virginica"))
  expect_equal(unname(coef(m)), unname(coef(fit)), tolerance = 1e-6)
})
