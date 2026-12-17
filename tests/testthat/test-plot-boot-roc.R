
# Setup ----
n    <- 40
true <- rep(c("control", "disease"), each = n)
pred <- withr::with_seed(1, c(rnorm(n, 0.3, 0.3), rnorm(n, 0.7, 0.3)))

# Testing ----
test_that("`plot_boot_roc()` returns a ggplot with the ROC and the CI95 band", {
  p <- plot_boot_roc(true, pred, "disease", nboot = 50, color = "blue")
  expect_s3_class(p, "ggplot")
  expect_no_warning(b <- ggplot2::ggplot_build(p))
  geoms <- vapply(p$layers, function(.l) class(.l$geom)[1L], "")
  expect_true("GeomRibbon" %in% geoms)
  expect_true("GeomLine" %in% geoms)
  rib <- b$data[[which(geoms == "GeomRibbon")]]
  expect_equal(nrow(rib), 100L)
  expect_true(all(rib$ymin >= 0 & rib$ymin <= 1))
  expect_true(all(rib$ymax >= 0 & rib$ymax <= 1))
  # the curve is the empirical ROC
  expect_equal(p$data, data.frame(roc_xy(true, pred, "disease")))
})

test_that("`plot_boot_roc()` does not use the deprecated `size`", {
  # `size` for lines and `element_line()` were deprecated in ggplot2 3.4.0
  expect_no_warning(
    ggplot2::ggplot_build(plot_boot_roc(true, pred, "disease", nboot = 20))
  )
})

test_that("`plot_boot_roc()` is reproducible, and `add = TRUE` gives layers", {
  a <- plot_boot_roc(true, pred, "disease", nboot = 30, r_seed = 5)
  b <- plot_boot_roc(true, pred, "disease", nboot = 30, r_seed = 5)
  expect_equal(a$layers[[length(a$layers)]]$data,
               b$layers[[length(b$layers)]]$data)
  lyr <- plot_boot_roc(true, pred, "disease", nboot = 30, add = TRUE)
  expect_type(lyr, "list")
  expect_false(inherits(lyr, "ggplot"))
})

test_that("bootstrap samples with 1 class are dropped, with a warning", {
  # `calc_emp_auc()` stopped for them: "Class labels are not binary"
  small_t <- c("a", "b", "a", "b", "a", "b", "a", "b")
  small_p <- c(0.1, 0.9, 0.3, 0.6, 0.2, 0.8, 0.4, 0.7)
  expect_warning(
    p <- plot_boot_roc(small_t, small_p, "b", nboot = 300, r_seed = 3),
    "bootstrap samples that had only 1 class"
  )
  expect_s3_class(p, "ggplot")
})

test_that("`.fit_roc_curve()` falls back to least squares, and can fail", {
  xy <- data.frame(roc_xy(true, pred, "disease"))
  pars <- .fit_roc_curve(xy)
  expect_named(pars, c("alpha", "beta"))
  expect_true(all(pars >= 0 & pars <= 1))
  expect_error(.fit_roc_curve(data.frame(x = c(0, 1), y = c(0, 1))),
               "Unable to fit the ROC curve")
  # `geom_rocfit()` gave `.rocFun()` missing `alpha`, later when drawing
  expect_error(geom_rocfit(data = data.frame(x = c(0, 1), y = c(0, 1))),
               "Unable to fit the ROC curve")
  expect_error(geom_rocfit(), "Must pass `data =`", fixed = TRUE)
})
