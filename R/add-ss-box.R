#' Add a Sensitivity/Specificity Box
#'
#' Add a shaded box, typically to a ROC curve, that
#' corresponds to the 95% joint binomial confidence interval
#' of the sensitivity and specificity.
#'
#' Recall that the ROC curve is `1 - specificity`, therefore the
#' added box involves internally inverting the specificity limits
#' so that the interval matches the plot.
#'
#' @inheritParams params
#' @param x A \verb{2x2} data frame or `tibble` containing the lower
#'   and upper CI95 joint confidence limits for sensitivity and specificity.
#'   A call to [calc_joint_CI95()] generates values in this specified format.
#'
#' @author Stu Field, Amanda Hiser
#'
#' @examples
#' g <- ggplot2::ggplot(data.frame(x = 0.2, y = 0.8), ggplot2::aes(x = x, y = y)) +
#'   ggplot2::geom_point(shape = 18, size = 3) +
#'   ggplot2::lims(x = 0:1, y = 0:1) +
#'   ggplot2::labs(y = "Sensitivity", x = "1 - Specificity")
#' g
#'
#' @export
add_ss_box <- function(x, col = "black", alpha = 0.35) {
  x <- as.matrix(x)
  stopifnot(
    "`x` must be a 2x2 tibble or matrix." = identical(dim(x), c(2L, 2L))
  )
  # `1 - specificity`: the *upper* limit of the specificity is on the left
  .add_box(left   = 1 - x[2L, 2L],
           right  = 1 - x[2L, 1L],
           bottom = x[1L, 1L],
           top    = x[1L, 2L],
           col    = col,
           alpha  = alpha)
}


#' Calculate Joint 95% CI
#'
#' Calculate the joint 95% confidence interval
#'   given sensitivity and specificity.
#'
#' @rdname add_ss_box
#'
#' @param sens `numeric(n)`. The sensitivity: \eqn{[0, 1]}.
#' @param spec `numeric(n)`. The specificity: \eqn{[0, 1]}.
#' @param n.controls `integer(1)`. Number of control or non-cases.
#' @param n.cases `integer(1)`. Number of cases/disease.
#' @return A \eqn{2x2} matrix containing rows of sensitivity and
#'   specificity respectively and columns of lower and upper 95%
#'   joint confidence intervals respectively.
#'
#' @author Mike Mehan
#'
#' @seealso [calc_ci_binom()]
#' @examples
#' # calculate CI95s for 80/80 sens/spec
#' ci95 <- calc_joint_CI95(0.8, 0.8, 35, 65)
#' ci95
#'
#' # unequal box due to class imbalance (65/35)
#' g + add_ss_box(ci95, col = "blue", alpha = 0.25)
#' @export
calc_joint_CI95 <- function(sens, spec, n.controls, n.cases) {
  rbind(
    sens = calc_ci_binom(sens, n = n.cases),
    spec = calc_ci_binom(spec, n = n.controls)
  )
}


#' Adds a background box to an existing plot area.
#'
#' All 4 sides are required (`add_ss_box()` always has them). It used to
#'   default the missing sides to `graphics::par("usr")`, which is *base*
#'   graphics, and is called whether the sides were given or not. That
#'   opened a graphics device: `plot_emp_roc()` wrote an `Rplots.pdf` in the
#'   working directory of any non-interactive session.
#'
#' @param bottom Value for the bottom of the box.
#' @param top Value for the top of the box.
#' @param left Value for the left side of the box.
#' @param right Value for the right side of the box.
#' @param col Color of the box.
#' @param alpha Shading value of the box, passed to [ggplot2::alpha()].
#'
#' @author Stu Field, Amanda Hiser
#'
#' @importFrom ggplot2 annotate
#' @noRd
.add_box <- function(bottom, top, left, right, col, alpha) {
  annotate("rect", xmin = left, xmax = right, ymin = bottom, ymax = top,
           fill = col, alpha = alpha)
}
