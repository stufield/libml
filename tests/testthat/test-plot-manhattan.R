
# Setup ----
tr <- create_train(simdata, class_response %in% c("control", "disease"),
                   group_var = class_response,
                   classes = c("control", "disease"))
withr::local_options(list(praise_usr = FALSE))

# Testing ----
test_that("`plot_manhattan()` plots a statistic for each feature, in order", {
  p <- suppressWarnings(plot_manhattan(tr, type = "t"))
  expect_s3_class(p, "ggplot")
  expect_no_warning(b <- ggplot2::ggplot_build(p))
  d <- p$data
  n_feat <- nrow(attr(simdata, "Col.Meta"))
  expect_equal(nrow(d), n_feat)
  expect_equal(d$x, seq_len(n_feat))
  # the order of the features in `data`, not of the p-values
  expect_equal(d$feature, intersect(names(tr), d$feature))
  expect_equal(levels(d$expression), c("UP", "DOWN"))
  expect_equal(as.character(d$expression), ifelse(d$plot_y > 0, "UP", "DOWN"))
  expect_equal(ggplot2::get_labs(p)$y, "t-Statistic")
  expect_equal(ggplot2::get_labs(p)$x, "Feature")
})

test_that("`plot_manhattan()` `type` is matched, and sets the statistic", {
  tt  <- suppressWarnings(plot_manhattan(tr, type = "t"))
  fc  <- suppressWarnings(plot_manhattan(tr, type = "log2"))
  ks  <- suppressWarnings(plot_manhattan(tr, type = "ks"))
  uni <- suppressWarnings(
    calc_univariate(tr, var = "class_response", test = "t.test")
  )
  expect_equal(tt$data$plot_y[order(tt$data$feature)],
               uni$t[order(uni$feature)])
  expect_true("log2fc" %in% names(calc_univariate(tr, "class_response", "log2fc")))
  expect_s3_class(fc, "ggplot")
  expect_equal(ggplot2::get_labs(ks)$y, "KS-Distance")
  expect_true(all(abs(ks$data$plot_y) <= 1))
})

test_that("`as_pvalue = TRUE` plots -log10 of the p-value with guide lines", {
  p <- suppressWarnings(plot_manhattan(tr, type = "t", as_pvalue = TRUE))
  expect_equal(p$data$plot_y, -log10(p$data$p_value))
  lines <- Filter(function(.l) inherits(.l$geom, "GeomHline"), p$layers)
  expect_length(lines, 1L)
  expect_equal(lines[[1L]]$data$yintercept, c(2, 3, 4))
  expect_no_warning(ggplot2::ggplot_build(p))
})

test_that("`as_pvalue = TRUE` is an error for log2FC, which has no p-value", {
  # the guard tested for `type == "median"`, which is not a type, so the
  #   plot was empty (all `NA`)
  expect_error(plot_manhattan(tr, type = "log2fc", as_pvalue = TRUE),
               "The `as_pvalue = TRUE` argument is invalid for `type =` 'log2fc'.",
               fixed = TRUE)
})

test_that("`plot_manhattan()` does not use the deprecated `size`", {
  expect_no_warning(ggplot2::ggplot_build(
    suppressWarnings(plot_manhattan(tr, type = "t", as_pvalue = TRUE))
  ))
  expect_error(plot_manhattan(tr, type = "foo"), "should be one of")
})
