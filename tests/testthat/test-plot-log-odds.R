
# Setup ----
true <- c("control", "control", "disease", "disease", "disease", "control",
          "disease", "control", "disease", "control")
pred <- c(0.1, 0.45, 0.6, 0.9, 0.3, 0.2, 0.55, 0.7, 0.8, 0.05)

# Testing ----
test_that("`plot_log_odds()` classifies each sample at the cutoff", {
  p <- plot_log_odds(true, pred, "disease")
  expect_s3_class(p, "ggplot")
  expect_no_warning(ggplot2::ggplot_build(p))
  d <- p$data
  expect_equal(nrow(d), length(true))
  expect_equal(d$log_odds, log(d$predict / (1 - d$predict)))
  # type: TP/FP above the cutoff, FN/TN below
  tab <- table(d$type)
  pos <- true == "disease"
  expect_equal(c(tab[["TP"]], tab[["FN"]]),
               c(sum(pred[pos] >= 0.5), sum(pred[pos] < 0.5)))
  expect_equal(c(tab[["FP"]], tab[["TN"]]),
               c(sum(pred[!pos] >= 0.5), sum(pred[!pos] < 0.5)))
  # the factor levels order the samples: FP, TN, TP, FN
  expect_equal(levels(d$type), c("FP", "TN", "TP", "FN"))
  expect_false(is.unsorted(as.integer(d$type)))
  expect_equal(d$y, seq_len(nrow(d)))
})

test_that("the cutoff is a vertical line in log-odds space", {
  p <- plot_log_odds(true, pred, "disease", cutoff = 0.7)
  vl <- Filter(function(.l) inherits(.l$geom, "GeomVline"), p$layers)
  expect_length(vl, 1L)
  expect_equal(vl[[1L]]$data$xintercept, log(0.7 / 0.3))
})

test_that("the x-axis is symmetric around 0, with whole limits", {
  b <- ggplot2::ggplot_build(plot_log_odds(true, pred, "disease"))
  lim <- b$layout$panel_params[[1L]]$x.range
  expect_equal(lim[1L], -lim[2L], tolerance = 0.1)
  expect_gte(lim[2L], max(abs(plot_log_odds(true, pred, "disease")$data$log_odds)))
})

test_that("extreme probabilities are thresholded to avoid `Inf`", {
  p <- plot_log_odds(true, replace(pred, c(1L, 4L), c(0, 1)), "disease")
  expect_true(all(is.finite(p$data$log_odds)))
  thresh <- .Machine$double.eps^0.5
  expect_equal(min(p$data$predict), thresh)
  expect_equal(max(p$data$predict), 1 - thresh)
})

test_that("`scramble = TRUE` re-orders the samples reproducibly", {
  a <- plot_log_odds(true, pred, "disease", scramble = TRUE)
  b <- plot_log_odds(true, pred, "disease", scramble = TRUE)
  expect_equal(a$data, b$data)
  expect_equal(sort(a$data$predict), sort(pred))
})

test_that("the y-axis label names the classes present, or is passed", {
  p <- plot_log_odds(true, pred, "disease")
  expect_equal(ggplot2::get_labs(p)$y, "Sample Order: FP-TN-TP-FN")
  p2 <- plot_log_odds(true, pred, "disease", y_lab = "My label")
  expect_equal(ggplot2::get_labs(p2)$y, "My label")
  # all classes predicted correctly: no FP or FN
  p3 <- plot_log_odds(c("a", "b"), c(0.1, 0.9), "b")
  expect_equal(ggplot2::get_labs(p3)$y, "Sample Order: TN-TP")
})

test_that("`plot_log_odds()` warns for `max_prob`, and checks `pos_class`", {
  expect_warning(plot_log_odds(true, pred, "disease", max_prob = 0.9),
                 "The `max_prob =` argument needs implementation.", fixed = TRUE)
  expect_error(plot_log_odds(true, pred, "diseaes"),
               "Please check spelling of `pos_class =` argument")
})
