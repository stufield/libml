
# Setup ----
geoms <- function(p) {
  unname(vapply(p$layers, function(.l) class(.l$geom)[1L], ""))
}
mapped <- function(p, aes) rlang::as_label(p$mapping[[aes]])
nb <- fit_nb(Species ~ ., data = tr_iris)

# plot.tr_data ----
test_that("the `tr_data` plot is a grouped CDF of a feature", {
  p <- plot(tr_iris, Sepal.Length)
  expect_s3_class(p, "ggplot")
  expect_no_warning(ggplot2::ggplot_build(p))
  expect_equal(geoms(p), "GeomStep")   # the layer of the eCDF stat
  expect_equal(mapped(p, "x"), "Sepal.Length")
  expect_equal(mapped(p, "colour"), "Species")            # by response
  expect_equal(names(p$data), c("Sepal.Length", "Species"))
  expect_equal(nrow(p$data), nrow(tr_iris))
})

test_that("`log = TRUE` log10-transforms the feature", {
  p <- plot(tr_iris, Sepal.Length, log = TRUE)
  expect_equal(p$data$Sepal.Length, log10(tr_iris$Sepal.Length))
})

test_that("`density = TRUE` plots the PDF, optionally filled", {
  p <- plot(tr_iris, Sepal.Length, density = TRUE)
  expect_equal(geoms(p), "GeomDensity")
  expect_no_warning(ggplot2::ggplot_build(p))
  expect_null(p$layers[[1L]]$mapping$fill)
  f <- plot(tr_iris, Sepal.Length, density = TRUE, fill = TRUE)
  expect_equal(rlang::as_label(f$layers[[1L]]$mapping$fill), "Species")
  expect_equal(ggplot2::get_labs(f)$y, "Probability Density")
  expect_no_warning(ggplot2::ggplot_build(f))
})

test_that("the internal CDF and PDF handle a single, ungrouped feature", {
  d <- data.frame(tr_iris)
  cdf <- plot_cdf(d, Sepal.Length)
  pdf <- plot_pdf(d, Sepal.Length)
  expect_equal(geoms(cdf), "GeomStep")
  expect_equal(geoms(pdf), "GeomDensity")
  expect_no_warning(ggplot2::ggplot_build(cdf))
  expect_no_warning(ggplot2::ggplot_build(pdf))
  expect_null(cdf$mapping$colour)
  filled <- plot_pdf(d, Sepal.Length, fill = TRUE)
  expect_no_warning(ggplot2::ggplot_build(filled))
  # `xlim` is a coordinate limit: the data are not dropped
  zoom <- plot_cdf(d, Sepal.Length, xlim = c(4, 6))
  expect_equal(zoom$coordinates$limits$x, c(4, 6))
})

# plot.libml_nb ----
test_that("`plot()` for `libml_nb` returns a PDF for each feature", {
  gg <- plot(nb, tr_iris)
  expect_type(gg, "list")
  expect_length(gg, 4L)
  for ( p in gg ) {
    expect_s3_class(p, "ggplot")
    expect_equal(geoms(p), "GeomDensity")
  }
  # the title is the feature, the x-axis `x_lab`
  expect_equal(vapply(gg, function(.p) ggplot2::get_labs(.p)$title, ""),
               get_model_features(nb))
  expect_equal(ggplot2::get_labs(gg[[1L]])$x, "value")
  gg2 <- plot(nb, tr_iris, x_lab = "RFU")
  expect_equal(ggplot2::get_labs(gg2[[1L]])$x, "RFU")
})

test_that("`plot()` for `libml_nb` can plot CDFs, a feature subset, and a sample", {
  cdf <- plot(nb, tr_iris, plot_type = "cdf", features = "Sepal.Length")
  expect_length(cdf, 1L)
  expect_equal(geoms(cdf[[1L]]), "GeomStep")
  # a sample adds a dashed vertical line at its value
  one <- plot(nb, tr_iris, features = "Sepal.Length", id = 70L)
  expect_true("GeomVline" %in% geoms(one[[1L]]))
  vl <- one[[1L]]$layers[[which(geoms(one[[1L]]) == "GeomVline")]]
  expect_equal(vl$data$xintercept, tr_iris$Sepal.Length[70L])
  none <- plot(nb, tr_iris, features = "Sepal.Length")
  expect_false("GeomVline" %in% geoms(none[[1L]]))
})

test_that("`plot()` for `libml_nb` makes a log-odds plot for 2 classes", {
  p <- plot(nb, tr_iris, plot_type = "log_odds")
  expect_s3_class(p, "ggplot")
  expect_equal(nrow(p$data), nrow(tr_iris))
  tr3 <- create_train(iris, group_var = Species)
  nb3 <- fit_nb(tr3)
  expect_error(plot(nb3, tr3, plot_type = "log_odds"),
               "Log-odds plots not supported for non-binary")
})

test_that("`plot()` for `libml_nb` uses the stored data, or needs it", {
  nbd <- fit_nb(Species ~ ., data = tr_iris, keep.data = TRUE)
  expect_length(plot(nbd, features = "Sepal.Width"), 1L)
  expect_error(plot(nb), "Must provide `data =` argumnet", fixed = TRUE)
  expect_error(plot(nb, iris))     # not a `tr_data`
})
