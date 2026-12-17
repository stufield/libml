
# Setup ----
withr::local_options(list(praise_usr = FALSE))
true <- rep(c("control", "disease"), each = 30L)
pred <- withr::with_seed(2, c(rnorm(30L, 0.4, 0.2), rnorm(30L, 0.6, 0.2)))
geoms <- function(p) {
  unname(vapply(p$layers, function(.l) class(.l$geom)[1L], ""))
}

# barplot_auc ----
test_that("`barplot_auc()` plots an AUC and error bar for each row", {
  auc_df <- do.call(rbind, lapply(1:3, function(.x) {
    data.frame(calc_emp_auc(true, withr::with_seed(.x, runif(60L)), "disease",
                            ci95 = TRUE))
  }))
  p <- barplot_auc(auc_df)
  expect_s3_class(p, "ggplot")
  expect_no_warning(ggplot2::ggplot_build(p))
  expect_equal(p$data$auc, auc_df$auc)
  expect_equal(levels(p$data$group), c("1", "2", "3"))    # implicit rownames
  expect_true(all(c("GeomBar", "GeomErrorbar") %in% geoms(p)))
  # named rows, in the order of the data (not alphabetical)
  rownames(auc_df) <- c("C", "A", "B")
  p2 <- barplot_auc(auc_df)
  expect_equal(levels(p2$data$group), c("C", "A", "B"))
  expect_false(inherits(p$coordinates, "CoordFlip"))
  expect_s3_class(barplot_auc(auc_df, flip = TRUE)$coordinates, "CoordFlip")
  expect_equal(ggplot2::get_labs(p)$y, "AUC")
})

# plot_bayes_boundary ----
test_that("`plot_bayes_boundary()` draws the posterior of the positive class", {
  d <- data.frame(F1 = tr_iris$Petal.Length, F2 = tr_iris$Sepal.Length,
                  class = tr_iris$Species)
  p <- plot_bayes_boundary(d, pos_class = "virginica", res = 20L)
  expect_s3_class(p, "ggplot")
  expect_no_warning(ggplot2::ggplot_build(p))
  expect_equal(nrow(p$data), 20L * 20L)
  expect_true(all(p$data$Pr >= 0 & p$data$Pr <= 1))
  expect_true(all(c("GeomRaster", "GeomContour", "GeomPoint") %in% geoms(p)))
  # the grid spans the range of the features
  expect_equal(range(p$data$F1), range(d$F1))
  expect_equal(range(p$data$F2), range(d$F2))
  # `Pr` is the probability of the positive class: high for virginica
  hi <- p$data$F1 > 5.5 & p$data$F2 > 6.5
  expect_gt(mean(p$data$Pr[hi]), 0.5)
})

test_that("`plot_bayes_boundary()` checks `data` and `res`", {
  d <- data.frame(F1 = tr_iris$Petal.Length, F2 = tr_iris$Sepal.Length,
                  class = tr_iris$Species)
  expect_error(plot_bayes_boundary(d[, 1:2], "virginica"),
               "`data` must have at *least* 3 columns", fixed = TRUE)
  expect_error(plot_bayes_boundary(d, "virginica", res = 2.5),
               "`res` must be integer.", fixed = TRUE)
})

# plot_uni_contrasts ----
test_that("`plot_uni_contrasts()` contrasts 2 univariate tables", {
  a <- calc_univariate(mtcars, var = "vs")
  b <- calc_univariate(mtcars, var = "mpg", "lm")
  p <- plot_uni_contrasts(a, b, cutoff = 0.005)
  expect_s3_class(p, "ggplot")
  expect_no_warning(ggplot2::ggplot_build(p))
  # the features in common: `vs` is not a feature of `a`, `mpg` of `b`
  common <- intersect(a$feature, b$feature)
  expect_setequal(p$data$feature, common)
  expect_equal(p$data$x_cutoff, p$data$p_value_x <= 0.005)
  expect_equal(p$data$xy, p$data$x_cutoff & p$data$y_cutoff)
  hv <- Filter(function(.l) inherits(.l$geom, c("GeomHline", "GeomVline")),
               p$layers)
  expect_length(hv, 2L)
  expect_equal(hv[[1L]]$data$yintercept, -log10(0.005))
  # labels are only added with `ident = TRUE`
  expect_false("GeomText" %in% geoms(p))
  expect_true("GeomText" %in% geoms(plot_uni_contrasts(a, b, ident = TRUE,
                                                       cutoff = 0.005)))
})

test_that("`plot_uni_contrasts()` default cutoff is Bonferroni, and checks input", {
  a <- calc_univariate(mtcars, var = "vs")
  b <- calc_univariate(mtcars, var = "mpg", "lm")
  p <- plot_uni_contrasts(a, b)
  n_common <- length(intersect(a$feature, b$feature))
  hv <- Filter(function(.l) inherits(.l$geom, "GeomHline"), p$layers)
  expect_equal(hv[[1L]]$data$yintercept, -log10(0.05 / n_common))
  expect_error(plot_uni_contrasts(data.frame(a), b),
               "Class of `x` and `y` is wrong.", fixed = TRUE)
})

# geom_roc ----
test_that("`geom_roc()` adds an outline and points as layers", {
  xy <- data.frame(roc_xy(true, pred, "disease"))
  g  <- ggplot2::ggplot(xy, ggplot2::aes(x, y))
  expect_length(geom_roc(), 2L)                          # outline and line
  expect_s3_class(geom_roc(outline = FALSE), "LayerInstance")   # line only
  expect_length(geom_roc(shape = 19), 3L)                # and points
  p <- g + geom_roc(shape = 19)
  expect_equal(geoms(p), c("GeomLine", "GeomLine", "GeomPoint"))
  expect_no_warning(ggplot2::ggplot_build(p))
  # a matrix is converted to a data frame
  m <- ggplot2::ggplot() +
    geom_roc(ggplot2::aes(x = x, y = y), data = roc_xy(true, pred, "disease"))
  expect_no_error(ggplot2::ggplot_build(m))
  expect_error(geom_roc(shape = 30), "must be a numeric in [0, 25]",
               fixed = TRUE)
})

test_that("`geom_rocfit()` adds a fitted function layer", {
  xy <- data.frame(roc_xy(true, pred, "disease"))
  p <- ggplot2::ggplot(xy, ggplot2::aes(x, y)) + geom_rocfit(data = xy)
  expect_equal(geoms(p), "GeomFunction")
  expect_no_warning(ggplot2::ggplot_build(p))
})

# calc_roc_fit ----
test_that("`calc_roc_fit()` fits alpha and beta by ML or LS", {
  xy <- data.frame(roc_xy(true, pred, "disease"))
  ml <- calc_roc_fit(xy)
  ls <- calc_roc_fit(xy, "LS")
  expect_named(ml, c("alpha", "beta"))
  expect_named(ls, c("alpha", "beta"))
  expect_true(all(ml >= 0 & ml <= 1))
  expect_true(all(ls >= 0 & ls <= 1))
  # the 2 methods give about the same curve
  expect_equal(unname(ml), unname(ls), tolerance = 0.2)
  # other start values converge to the same optimum
  expect_equal(calc_roc_fit(xy, start = c(alpha = 0.3, beta = 0.6)), ml,
               tolerance = 1e-2)
  expect_equal(calc_roc_fit(as.matrix(xy)), ml)
})

test_that("`calc_roc_fit()` is `NULL` if the fit fails", {
  expect_null(calc_roc_fit(data.frame(x = c(0, 1), y = c(0, 1))))
  expect_null(calc_roc_fit(data.frame(x = c(0, 1), y = c(0, 1)), "LS"))
  expect_error(calc_roc_fit(data.frame(x = 0:1, y = 0:1), "foo"), "should be one of")
})
