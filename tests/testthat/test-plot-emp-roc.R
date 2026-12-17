
# Setup ----
withr::local_options(list(signal.quiet = TRUE))
true <- rep(c("control", "disease"), each = 50L)
pred <- withr::with_seed(8, c(rnorm(50L, 0.4, 0.2), rnorm(50L, 0.6, 0.2)))

geoms <- function(p) vapply(p$layers, function(.l) class(.l$geom)[1L], "")
auc_label <- function(p) {
  lyr <- p$layers[[which(geoms(p) == "GeomText")[1L]]]
  lyr$aes_params$label
}

# Testing ----
test_that("`plot_emp_roc()` returns a ggplot of the ROC with an AUC label", {
  p <- plot_emp_roc(true, pred, "disease")
  expect_s3_class(p, "ggplot")
  expect_no_warning(ggplot2::ggplot_build(p))
  expect_equal(p$data, data.frame(roc_xy(true, pred, "disease")))
  expect_equal(ggplot2::get_labs(p)$x, "1 - Specificity")
  expect_equal(ggplot2::get_labs(p)$y, "Sensitivity")
  a <- calc_emp_auc(true, pred, "disease", ci95 = TRUE)
  expect_equal(
    auc_label(p),
    paste(NULL, "AUC:", sprintf("%0.3f (%0.3f, %0.3f)",
                                a$auc, a$lower.limit, a$upper.limit))
  )
})

test_that("`plot_emp_roc()` draws the operating point at the `cutoff`", {
  p <- plot_emp_roc(true, pred, "disease", cutoff = 0.5)
  pts <- Filter(function(.l) inherits(.l$geom, "GeomPoint"), p$layers)
  pt  <- pts[[length(pts)]]$data   # the last point layer is the cutoff
  rd  <- create_roc_data(true, pred, "disease", cutoffs = 0.5)
  expect_equal(pt$sensitivity, rd$sensitivity)
  expect_equal(pt$specificity, rd$specificity)
  # no point, nor boxes if `cutoff = NA`
  p_na <- plot_emp_roc(true, pred, "disease", cutoff = NA)
  expect_lt(length(p_na$layers), length(p$layers))
})

test_that("a negative `cutoff` is the max perpendicular distance", {
  p   <- plot_emp_roc(true, pred, "disease", cutoff = -1)
  pts <- Filter(function(.l) inherits(.l$geom, "GeomPoint"), p$layers)
  pt  <- pts[[length(pts)]]$data
  cut <- get_max_cutoff(true, pred, "disease")
  rd  <- create_roc_data(true, pred, "disease", cutoffs = cut)
  expect_equal(pt$sensitivity, rd$sensitivity)
  expect_equal(pt$specificity, rd$specificity)
})

test_that("`boxes = FALSE` draws the CI95 as segments at each point", {
  with_box <- plot_emp_roc(true, pred, "disease", boxes = TRUE)
  no_box   <- plot_emp_roc(true, pred, "disease", boxes = FALSE)
  expect_true("GeomRect" %in% geoms(with_box))
  expect_false("GeomRect" %in% geoms(no_box))
  expect_equal(sum(geoms(no_box) == "GeomSegment"), 2L)
  expect_no_warning(ggplot2::ggplot_build(no_box))
  # no CI95 at all
  none <- plot_emp_roc(true, pred, "disease", ci95 = FALSE)
  expect_false(any(c("GeomRect", "GeomSegment") %in% geoms(none)))
})

test_that("`plot_fit` plots the fit, alone or with the empirical ROC", {
  base <- plot_emp_roc(true, pred, "disease")
  fit  <- plot_emp_roc(true, pred, "disease", plot_fit = TRUE)
  both <- plot_emp_roc(true, pred, "disease", plot_fit = "both")
  expect_false("GeomFunction" %in% geoms(base))
  expect_true("GeomFunction" %in% geoms(fit))
  expect_true(all(c("GeomFunction", "GeomLine") %in% geoms(both)))
  expect_false("GeomLine" %in% geoms(fit))
  expect_no_warning(ggplot2::ggplot_build(both))
})

test_that("`boot_auc = TRUE` labels the bootstrap AUC", {
  p <- plot_emp_roc(true, pred, "disease", boot_auc = TRUE)
  # the plot sorts by the predictions first, so the resampling is of that
  ord <- order(pred, decreasing = TRUE)
  a <- calc_boot_auc(true[ord], pred[ord], "disease", nboot = 1000,
                     r_seed = 1001)
  expect_equal(
    auc_label(p),
    paste(NULL, "AUC:", sprintf("%0.3f (%0.3f, %0.3f)",
                                a$auc, a$lower.limit, a$upper.limit))
  )
})

test_that("`auc = FALSE` and `auc_label` change the annotation", {
  expect_false("GeomText" %in% geoms(plot_emp_roc(true, pred, "disease",
                                                  auc = FALSE)))
  p <- plot_emp_roc(true, pred, "disease", auc_label = "Model A")
  expect_match(auc_label(p), "^Model A AUC: ")
})

test_that("`add = 1L` returns layers to add, with the AUC shifted down", {
  p0 <- plot_emp_roc(true, pred, "disease", col = "red")
  lyr <- plot_emp_roc(true, pred, "disease", col = "blue", add = 1L)
  expect_type(lyr, "list")
  expect_false(inherits(lyr, "ggplot"))
  both <- p0 + lyr
  expect_s3_class(both, "ggplot")
  expect_no_warning(ggplot2::ggplot_build(both))
  txt <- Filter(function(.l) inherits(.l$geom, "GeomText"), both$layers)
  expect_length(txt, 2L)
  # vjust of the 2nd: 0 + `auc_shift` (1.25) * add
  expect_equal(txt[[1L]]$aes_params$vjust, 0)
  expect_equal(txt[[2L]]$aes_params$vjust, 1.25)
})

test_that("`do_grid = FALSE` removes the diagonal", {
  expect_true("GeomAbline" %in% geoms(plot_emp_roc(true, pred, "disease")))
  expect_false("GeomAbline" %in% geoms(plot_emp_roc(true, pred, "disease",
                                                    do_grid = FALSE)))
})

test_that("`debug = TRUE` prints the values, and a note", {
  withr::local_options(list(signal.quiet = FALSE))
  # the rules are signaled as messages, the values are printed
  out <- capture.output(
    msg <- testthat::capture_messages(
      p <- plot_emp_roc(true, pred, "disease", debug = TRUE)
    )
  )
  expect_match(paste(msg, collapse = "\n"), "Debugging")
  expect_match(paste(msg, collapse = "\n"), "Values Top")
  expect_match(paste(out, collapse = "\n"), "pos_class")
  expect_s3_class(p, "ggplot")
  expect_true("GeomText" %in% geoms(p))
  # the cutoff labels sit on the curve: x = 1 - specificity, y = sensitivity
  #   (`y` was the specificity)
  txt <- p$layers[[which(geoms(p) == "GeomText")[1L]]]
  expect_equal(rlang::as_label(txt$mapping$y), "sensitivity")
  expect_equal(rlang::as_label(txt$mapping$x), "1 - specificity")
})

test_that("`plot_emp_roc()` checks its arguments", {
  expect_error(plot_emp_roc(true, pred),
               "You *must* pass a `pos_class =` argument", fixed = TRUE)
  expect_error(plot_emp_roc(true, pred, "disease", cutoff_shape = 5),
               "The `cutoff_shape =` argument must be 21 - 25")
  expect_error(plot_emp_roc(true, pred, "other"), "pos_class %in% truth")
})
