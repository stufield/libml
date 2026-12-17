
# Setup ----
df  <- data.frame(tr_iris[, -5L], Species = tr_iris$Species)
fat <- stats::glm(Species ~ ., data = df, family = "binomial")
lm_fat <- stats::lm(Sepal.Length ~ ., data = df[, -5L])

# Testing ----
test_that("`stripLMC()` strips the `glm` elements named in the docs", {
  slim <- stripLMC(fat)
  expect_s3_class(slim, "glm")
  # these were never stripped: `x$fitted` made a *new* element and the
  #   real `fitted.values` (n values) stayed
  expect_length(fat$fitted.values, nrow(df))
  expect_length(slim$fitted.values, 0L)
  expect_length(slim$linear.predictors, 0L)
  expect_length(slim$effects, 0L)
  expect_length(slim$weights, 0L)
  expect_equal(nrow(slim$model), 0L)
  expect_equal(nrow(slim$data), 0L)
  expect_false("fitted" %in% names(slim))   # no stray element
  expect_equal(slim$call, call("dummy_call"))
})

test_that("`stripLMC()` strips the `lm` elements", {
  slim <- stripLMC(lm_fat)
  expect_s3_class(slim, "lm")
  expect_length(slim$fitted.values, 0L)
  expect_length(slim$effects, 0L)
  expect_length(slim$assign, 0L)
  expect_length(slim$xlevels, 0L)
  expect_equal(nrow(slim$model), 0L)
  expect_false("fitted" %in% names(slim))
})

test_that("a stripped model is smaller but predicts the same", {
  slim <- stripLMC(fat)
  expect_lt(as.numeric(object.size(unclass(slim))),
            as.numeric(object.size(unclass(fat))))
  expect_equal(unname(predict(slim, df, type = "response")),
               unname(predict(fat, df, type = "response")))
  expect_equal(coef(slim), coef(fat))
})

test_that("`stripLMC()` errors for models that are not `lm` or `glm`", {
  expect_error(stripLMC(1:3), "Only valid models for `stripLMC\\(\\)` are")
  expect_error(stripLMC(list()), "Only valid models")
})

test_that("`strip = TRUE` is honored by all the `fit_logistic()` methods", {
  # the data frame and matrix methods dropped `strip`
  full <- fit_logistic(df, "Species")
  a <- fit_logistic(Species ~ ., data = df, strip = TRUE)
  b <- fit_logistic(df, "Species", strip = TRUE)
  c <- fit_logistic(as.matrix(df[, -5L]), y = df$Species, strip = TRUE)
  d <- fit_logistic(tr_iris, strip = TRUE)
  expect_length(full$fitted.values, nrow(df))
  for ( m in list(a, b, c, d) ) {
    expect_length(m$fitted.values, 0L)
    expect_equal(nrow(m$model), 0L)
  }
  expect_equal(coef(b), coef(full))
  expect_equal(coef(c), coef(full), ignore_attr = TRUE)
})
