
# Setup ----
# with iris dataset (2-classes)
iris2 <- dplyr::filter(iris, Species != "versicolor") |> refactor_data()
nb2c <- fit_nb(Species ~ ., data = iris2)
nb2c_data <- fit_nb(Species ~ ., data = iris2, keep.data = TRUE)

# with full iris dataset (3-classes)
nb3c  <- fit_nb(Species ~ ., data = iris)
nb3cd <- fit_nb(Species ~ ., data = iris, keep.data = TRUE)

# Testing ----
test_that("the `fit_nb()` 2 class unit test generates expected output", {
  expect_s3_class(nb2c, "libml_nb")
  expect_false(nb2c$data)
  pars <- matrix(c(4.9440828, 6.4808605, 0.3338141, 0.5965711,
                   3.3557601, 2.8981603, 0.3621399, 0.2915487,
                   1.4085769, 5.4466972, 0.1485469, 0.5653423,
                   0.16971777, 1.96307633, 0.07082684, 0.30792673),
                 ncol = 4L)
  colnames(pars) <- c("Sepal.Length", "Sepal.Width",
                      "Petal.Length", "Petal.Width")
  expect_equal(vapply(nb2c$tables, function(.x) as.numeric(.x), double(4)), pars)
  expect_equal(sum(nb2c$apriori), 100)
  expect_named(nb2c$apriori, c("setosa", "virginica"))
  expect_s3_class(nb2c_data$data, "data.frame")
  expect_s3_class(nb2c_data, "libml_nb")
})

test_that("robust naiveBayes 3 class unit test", {
  expect_s3_class(nb3c, "libml_nb")
  pars <- matrix(c(4.9440828, 3.3557601, 1.4085769, 0.16971777,
                   5.8620749, 2.7373713, 4.2407807, 1.27408314,
                   6.4808605, 2.8981603, 5.4466972, 1.96307633,
                   0.3338141, 0.3621399, 0.1485469, 0.07082684,
                   0.5457867, 0.3140914, 0.4565049, 0.2025109,
                   0.5965711, 0.2915487, 0.5653423, 0.30792673),
                 ncol = 4, byrow = TRUE)
  colnames(pars) <- c("Sepal.Length", "Sepal.Width",
                      "Petal.Length", "Petal.Width")
  expect_equal(vapply(nb3c$tables, function(.x) as.numeric(.x), double(6)), pars)
  expect_equal(sum(nb3c$apriori), 150)
  expect_named(nb3c$apriori, c("setosa", "versicolor", "virginica"))
  expect_false(nb3c$data)
})

test_that("`libml_nb` predict method generates correct values", {
  preds <- c(2.583911e-22, 1.205645e-21, 9.252954e-23,
             1.319086e-21, 8.465865e-23, 1.740150e-16)
  expect_equal(head(predict(nb2c, iris2, type = "post"))$virginica, preds)
  expect_equal(head(predict(nb2c, iris2, type = "post"))$setosa, rep(1, 6L))
  # type param is identical b/w post & raw
  expect_equal(
    predict(nb2c, iris2),  # default: "raw"
    predict(nb2c, iris2, type = "post")
  )
})

test_that("the predict method `type = class` returns correct 2 class", {
  pred <- predict(nb2c, iris2, type = "class")
  expect_s3_class(pred, "factor")
  expect_length(pred, nrow(iris2))
  expect_equal(levels(pred), levels(iris2$Species))
  expect_equal(sum(pred == iris2$Species), 100)
})

test_that("the predict method `type = class` returns correct 3 class", {
  pred <- predict(nb3c, iris, type = "class")
  expect_s3_class(pred, "factor")
  expect_length(pred, nrow(iris))
  expect_equal(levels(pred), levels(iris$Species))
  expect_equal(sum(pred != iris$Species), 8)   # 8 incorrect predictions
})

test_that("`libml_nb` plot method unit test", {
  expect_error(plot(nb2c, plot.type = "log"))
  expect_error(plot(nb2c, plot.type = "plot"))
  expect_error(plot(nb3c, iris, plot.type = "log"))
  expect_error(plot(nb3cd, plot.type = "log"))
})

# Unused levels ----
test_that("an unused factor level is dropped, and does not misalign classes", {
  # the tables had 2 rows (classes) but `$levels` had 3, so `predict()`
  #   recycled the likelihood matrix: "setosa" rows were "virginica"
  d <- iris2
  d$Species <- factor(d$Species, levels = c(levels(d$Species), "extra"))
  m <- expect_no_error(fit_nb(Species ~ ., data = d))
  expect_equal(m$levels, c("setosa", "virginica"))
  expect_equal(unname(unlist(lapply(m$tables, nrow))), rep(2L, 4L))
  expect_equal(predict(m, d, type = "class"),
               predict(nb2c, iris2, type = "class"))
  expect_equal(predict(m, d), predict(nb2c, iris2))
})

# predict ----
test_that("`predict()` errors clearly if features are missing from `newdata`", {
  # was "All features must be numeric."
  expect_error(predict(nb2c, iris2[, c("Sepal.Length", "Petal.Length")]),
               "Model features missing from `newdata`: 'Sepal.Width', 'Petal.Width'")
  expect_error(predict(nb2c, data.frame(a = 1:3)),
               "No common features between `model` and `newdata`.",
               fixed = TRUE)
  expect_error(predict(nb2c, transform(iris2, Sepal.Length = "a")),
               "All features must be numeric.", fixed = TRUE)
})

test_that("`predict()` ignores extra columns, in any order", {
  nd <- iris2[, c("Species", rev(names(iris2)[1:4]))]
  expect_equal(predict(nb2c, nd), predict(nb2c, iris2))
})

test_that("`predict()` with `threshold` limits the likelihoods", {
  p <- predict(nb2c, iris2, threshold = 0.01)
  expect_false(isTRUE(all.equal(p, predict(nb2c, iris2))))
  expect_error(predict(nb2c, iris2, threshold = "a"),
               "`threshold` must be a scalar double.", fixed = TRUE)
})

# Far from the data ----
test_that("`predict()` is not an error far from the data, where the density is 0", {
  far <- iris2[1:3, ]
  far$Sepal.Length <- c(1e3, -1e3, 1e4)    # the density is 0 in both classes
  p <- suppressWarnings(predict(nb2c, far))   # was `if (NA)`: an error
  expect_false(anyNA(p))
  expect_equal(rowSums(p), rep(1, 3L), ignore_attr = TRUE)
  expect_true(all(p == 0 | p == 1))            # all of it to 1 class
  cls <- suppressWarnings(predict(nb2c, far, type = "class"))
  expect_s3_class(cls, "factor")
  expect_false(anyNA(cls))
})

test_that("`predict()` with many features does not underflow to `NaN`", {
  # the posterior of each class is exp(-1000s): 0/0 = `NaN` for both
  withr::local_seed(1L)
  many <- as.data.frame(matrix(rnorm(40L * 300L), 40L, 300L))
  many$y <- factor(rep(c("a", "b"), 20L))
  fit <- fit_nb(y ~ ., data = many)
  p <- suppressWarnings(predict(fit, many[1:3, -301L] * 3))
  expect_false(anyNA(p))
  expect_equal(rowSums(p), rep(1, 3L), ignore_attr = TRUE)
})

test_that("`predict()` is the same as before for values near the data", {
  p <- predict(nb2c, iris2)
  expect_equal(rowSums(p), rep(1, nrow(iris2)), ignore_attr = TRUE)
  # the posterior from the likelihoods, not their logs
  dens <- function(i, cls) {
    prod(vapply(names(nb2c$tables), function(ft) {
      pars <- nb2c$tables[[ft]][cls, ]
      dnorm(iris2[[ft]][i], pars[["mu"]], pars[["sigma"]])
    }, 1))
  }
  i <- 7L
  num <- vapply(nb2c$levels, function(cls) {
    dens(i, cls) * prop.table(nb2c$apriori)[[cls]]
  }, 1)
  expect_equal(unlist(p[i, ]), num / sum(num), ignore_attr = TRUE)
})

# Input checks ----
test_that("`fit_nb()` checks its input", {
  df <- data.frame(iris2[, 1:4])
  expect_warning(fit_nb(df, y = as.character(iris2$Species)),
                 "will perform better if `y` is a factor")
  expect_error(fit_nb(df$Sepal.Length, y = iris2$Species),
               "Argument `x` appears to be a vector")
  d <- df
  d$y <- iris2$Species
  expect_error(fit_nb(d, y = iris2$Species),
               "The variable 'y' is included in the predictors")
  expect_error(fit_nb(Species ~ ., data = as.matrix(iris2[, 1:4])),
               "handles data frames only")
})

test_that("`fit_nb()` default, formula and `tr_data` methods agree", {
  m_form <- fit_nb(Species ~ ., data = tr_iris)
  m_tr   <- fit_nb(tr_iris)
  m_def  <- fit_nb(data.frame(tr_iris[, -5L]), y = tr_iris$Species)
  expect_equal(m_form$tables, m_tr$tables, ignore_attr = TRUE)
  expect_equal(m_form$tables, m_def$tables, ignore_attr = TRUE)
  expect_equal(m_form$apriori, m_def$apriori, ignore_attr = TRUE)
  expect_equal(m_tr$response, "Species")
})

test_that("`print()` for `libml_nb` shows the call and parameters", {
  expect_output(print(nb2c), "Robust Naive Bayes Classifier")
  expect_output(print(nb2c), "A-priori probabilities")
  out <- capture.output(res <- print(nb2c))
  expect_s3_class(res, "tbl_df")
  expect_equal(res$parameter[1:2], c("setosa_mu", "virginica_mu"))
})

test_that("`get_model_features()` and `get_model_coef()` work for `libml_nb`", {
  expect_equal(get_model_features(nb2c), names(iris2)[1:4])
  expect_null(get_model_coef(nb2c))
})

test_that("`check_nb_bias()` flags features with an excessive influence", {
  ok <- matrix(c(0.5, 0.4, 0.3, 0.6), nrow = 2L, byrow = TRUE,
               dimnames = list(c("a", "b"), c("f1", "f2")))
  expect_null(check_nb_bias(log(ok)))      # the log-likelihoods
  # the log-likelihood of f1 is ~0 for class b: ratio of f2 to f1 is huge
  bad <- matrix(c(0.5, 0.4, 0.999999, 0.1), nrow = 2L, byrow = TRUE,
                dimnames = list(c("a", "b"), c("f1", "f2")))
  expect_equal(check_nb_bias(log(bad)), "f2")
  expect_null(check_nb_bias(log(bad), max_lr = 1e12))
})

test_that("`check_nb_bias()` is not an error for a likelihood of 0 (log = -Inf)", {
  # -Inf / -Inf is `NaN`: "missing value where TRUE/FALSE needed" in an `if ()`
  zero <- matrix(0, nrow = 2L, ncol = 2L,
                 dimnames = list(c("a", "b"), c("f1", "f2"))) |> log()
  expect_no_error(res <- check_nb_bias(zero))
  expect_null(res)
})

# Discrete and integer predictors ----
test_that("integer predictors use the mean and sd of each class", {
  x <- data.frame(a = c(1L, 2L, 3L, 4L, 2L, 3L))
  y <- factor(c("x", "x", "x", "y", "y", "y"))
  m <- fit_nb(x, y = y)
  tab <- m$tables$a
  expect_equal(as.numeric(tab[, "mu"]), c(2, 3))
  expect_equal(as.numeric(tab[, "sigma"]), c(1, 1))
})

test_that("categorical predictors give class-conditional proportions", {
  x <- data.frame(a = c(1, 2, 3, 4.5, 2, 3.1),
                  b = factor(c("u", "v", "u", "v", "u", "u")))
  y <- factor(c("x", "x", "x", "y", "y", "y"))
  m <- fit_nb(x, y = y)
  expect_equal(as.numeric(m$tables$b), c(2 / 3, 2 / 3, 1 / 3, 1 / 3))  # by col
  # Laplace smoothing adds to every cell
  ms <- fit_nb(x, y = y, laplace = 1)
  expect_equal(as.numeric(ms$tables$b), c(3 / 5, 3 / 5, 2 / 5, 2 / 5))
  # `predict()` handles numeric features only
  expect_error(predict(m, x), "All features must be numeric.", fixed = TRUE)
})
