
# Setup ----
ci95 <- calc_joint_CI95(0.8, 0.8, n.controls = 35, n.cases = 65)

# Testing ----
test_that("`calc_joint_CI95()` returns the CI95 of sensitivity and specificity", {
  expect_true(is.matrix(ci95) || is.data.frame(ci95))
  expect_equal(dim(ci95), c(2L, 2L))
  expect_equal(rownames(ci95), c("sens", "spec"))
  # sensitivity uses the cases (65); specificity the controls (35)
  sens <- calc_ci_binom(0.8, 65)
  spec <- calc_ci_binom(0.8, 35)
  m <- as.matrix(ci95)
  expect_equal(unname(m["sens", ]), c(sens$lower, sens$upper))
  expect_equal(unname(m["spec", ]), c(spec$lower, spec$upper))
  # fewer controls: a wider interval for the specificity
  expect_gt(diff(m["spec", ]), diff(m["sens", ]))
})

test_that("`add_ss_box()` makes a box in ROC space (1 - specificity)", {
  box <- add_ss_box(ci95, col = "blue", alpha = 0.25)
  m   <- as.matrix(ci95)
  expect_s3_class(box, "LayerInstance")
  expect_s3_class(box$geom, "GeomRect")
  expect_equal(box$data$xmin, 1 - m["spec", 2L], ignore_attr = TRUE)  # 1 - upper
  expect_equal(box$data$xmax, 1 - m["spec", 1L], ignore_attr = TRUE)  # 1 - lower
  expect_equal(box$data$ymin, m["sens", 1L], ignore_attr = TRUE)
  expect_equal(box$data$ymax, m["sens", 2L], ignore_attr = TRUE)
  expect_equal(box$aes_params$fill, "blue")
  expect_equal(box$aes_params$alpha, 0.25)
  # the box is left < right, and bottom < top
  expect_lt(box$data$xmin, box$data$xmax)
  expect_lt(box$data$ymin, box$data$ymax)
})

test_that("`add_ss_box()` can be added to a plot", {
  g <- ggplot2::ggplot(data.frame(x = 0.2, y = 0.8), ggplot2::aes(x, y)) +
    ggplot2::geom_point()
  expect_no_error(ggplot2::ggplot_build(g + add_ss_box(ci95)))
  expect_length((g + add_ss_box(ci95))$layers, 2L)
})

test_that("`add_ss_box()` checks `x`", {
  expect_error(add_ss_box(matrix(1:6, 2L)), "must be a 2x2 tibble or matrix.",
               fixed = TRUE)
  expect_no_error(add_ss_box(data.frame(a = c(0.1, 0.2), b = c(0.3, 0.4))))
})

test_that("`add_ss_box()` does not open a graphics device", {
  # `par("usr")` is base graphics; it opened a device, which wrote an
  #   `Rplots.pdf` in the working directory when not interactive
  withr::local_dir(withr::local_tempdir())
  before <- grDevices::dev.list()
  add_ss_box(ci95)
  expect_equal(grDevices::dev.list(), before)
  expect_false(file.exists("Rplots.pdf"))
})
