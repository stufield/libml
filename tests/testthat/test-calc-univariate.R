
# Setup ----
withr::local_options(list(praise_usr = FALSE))
mt <- mtcars
mt$carb <- as.factor(mt$carb)

# Testing ----
test_that("`calc_univariate()` returns a `uni_tbl` of the features ranked", {
  x <- calc_univariate(mtcars, "vs")
  expect_s3_class(x, "uni_tbl")
  expect_s3_class(x, "tbl_df")
  expect_named(x, c("feature", "t", "p_value", "fdr", "p_bonferroni", "rank"))
  expect_equal(nrow(x), ncol(mtcars) - 1L)
  expect_setequal(x$feature, setdiff(names(mtcars), "vs"))
  expect_equal(x$rank, seq_len(nrow(x)))
  expect_false(is.unsorted(x$p_value))         # sorted by p-value
  expect_equal(x$fdr, p.adjust(x$p_value, "fdr"))
  expect_equal(x$p_bonferroni, p.adjust(x$p_value, "bonferroni"))
  expect_true(all(x$p_bonferroni >= x$p_value))
})

test_that("the t-statistic is the same as `t.test()`, with the sign flipped", {
  x <- calc_univariate(mtcars, "vs")
  tt <- t.test(mpg ~ vs, data = mtcars)
  # sign: positive if class 1 > class 2
  expect_equal(x$t[x$feature == "mpg"], unname(tt$statistic) * -1)
  expect_equal(x$p_value[x$feature == "mpg"], tt$p.value)
})

test_that("`calc_univariate()` works for the Wilcoxon, KS, and Kruskal tests", {
  w <- calc_univariate(mtcars, "vs", "wilcox")
  expect_named(w, c("feature", "U", "p_value", "fdr", "p_bonferroni", "rank"))
  expect_equal(calc_univariate(mtcars, "vs", "mw")$U, w$U)  # alias
  k <- calc_univariate(mtcars, "cyl", "kw")
  expect_named(k, c("feature", "H", "p_value", "fdr", "p_bonferroni", "rank"))
  expect_equal(k$H[k$feature == "mpg"],
               unname(kruskal.test(mpg ~ cyl, data = mtcars)$statistic))
  ks <- suppressWarnings(calc_univariate(mtcars, "vs", "ks"))
  expect_named(ks, c("feature", "ks_dist", "p_value", "fdr", "p_bonferroni",
                     "rank"))
  expect_true(all(abs(ks$ks_dist) <= 1))
})

test_that("the KS distance is signed by the direction of the medians", {
  # the sign is negative if class 2 has the larger median
  ks <- suppressWarnings(calc_univariate(mtcars, "vs", "ks"))
  med <- tapply(mtcars$mpg, mtcars$vs, median)
  expect_equal(sign(ks$ks_dist[ks$feature == "mpg"]),
               unname(ifelse(med[2L] > med[1L], 1, -1)))
})

test_that("`calc_univariate()` for `lm` and `logistic` give slope and odds", {
  l <- calc_univariate(mtcars, "mpg", "lm")
  expect_named(l, c("feature", "intercept", "slope", "t_slope", "p_value",
                    "fdr", "p_bonferroni", "rank"))
  fit <- stats::lm(wt ~ mpg, data = mtcars)  # feature ~ var
  expect_equal(l$slope[l$feature == "wt"], unname(coef(fit)[2L]))
  expect_equal(l$intercept[l$feature == "wt"], unname(coef(fit)[1L]))
  g <- suppressWarnings(calc_univariate(mtcars, "vs", "logistic"))
  expect_true(all(c("intercept", "slope", "odds_ratio", "p_value") %in% names(g)))
  expect_equal(g$odds_ratio, exp(g$slope))
})

test_that("`calc_univariate()` for `cor` takes the method via `...`", {
  r <- suppressWarnings(calc_univariate(mtcars, "mpg", "cor"))
  rho <- suppressWarnings(calc_univariate(mtcars, "mpg", "cor", method = "spear"))
  expect_true("r" %in% names(r))
  expect_true("rho" %in% names(rho))
  expect_equal(r$r[r$feature == "wt"], cor(mtcars$mpg, mtcars$wt))
  expect_equal(rho$rho[rho$feature == "wt"],
               cor(mtcars$mpg, mtcars$wt, method = "spearman"))
})

test_that("`calc_univariate()` for `log2fc` has no p-values", {
  fc <- calc_univariate(mtcars, "vs", "log2fc")
  expect_true("log2fc" %in% names(fc))
  expect_true(all(is.na(fc$p_value)))
  med <- tapply(mtcars$mpg, mtcars$vs, median)
  expect_equal(fc$log2fc[fc$feature == "mpg"], unname(log2(med[2L] / med[1L])))
  # ordered by the absolute fold change (the p-value held that, then was NA'd)
  expect_false(is.unsorted(rev(abs(fc$log2fc))))
})

test_that("`calc_univariate()` for `mackwolfe` uses the factor levels", {
  mw <- calc_univariate(mt, "carb", "mackwolfe", peak = "jt")
  expect_named(mw, c("feature", "Ap", "Astar", "n", "peak", "p_value", "fdr",
                     "p_bonferroni", "rank"))
  expect_true(all(mw$n == nrow(mtcars)))
  expect_false("carb" %in% mw$feature)
})

test_that("`calc_univariate()` finds the features of a SOMAscan `soma_adat`", {
  uni <- suppressWarnings(
    calc_univariate(simdata, "class_response", "wilcox")
  )
  expect_true(all(c("feature", "SeqId", "Target", "p_value") %in% names(uni)))
  expect_equal(nrow(uni), nrow(attr(simdata, "Col.Meta")))
})

test_that("`calc_univariate()` checks its input", {
  expect_error(calc_univariate(as.matrix(mtcars), "vs"),
               "`data` must be a `data.frame` object.", fixed = TRUE)
  expect_error(calc_univariate(mtcars, 1L), "`var` must be a character string")
  # was an unclear error from `map()` about an object not found
  expect_error(calc_univariate(mtcars, "nope"),
               "`var` must be a single column of `data`.", fixed = TRUE)
  expect_error(calc_univariate(mtcars, c("vs", "am")),
               "`var` must be a single column of `data`.", fixed = TRUE)
  # was "object 'p_value' not found"
  expect_error(
    calc_univariate(data.frame(a = c("x", "y"), b = c("u", "v")), "a"),
    "There are no numeric features in `data` to test.", fixed = TRUE
  )
  expect_error(calc_univariate(mtcars, "vs", "foo"), "should be one of")
})

test_that("the internal `.format_test()` errors for an unknown class", {
  expect_error(.format_test(1:3), "No `format_test()` method for class",
               fixed = TRUE)
})
