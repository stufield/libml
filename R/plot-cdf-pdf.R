



#' Plot CDFs
#'
#' Plot either grouped or single eCDF of continuous variables.
#' @importFrom ggplot2 ggplot aes scale_color_manual stat_ecdf
#' @importFrom ggplot2 coord_cartesian scale_x_continuous
#' @importFrom ggplot2 scale_y_continuous labs
#' @importFrom rlang enquo enquos
#'
#' @noRd
plot_cdf <- function(data, var, group = NULL, xlim = NULL, ...) {

  var   <- enquo(var)
  group <- enquo(group)
  vars  <- unname(c(var, group, enquos(...)))
  if ( rlang::quo_is_null(group) ) {
    p <- select(data, !!!vars) |>
      ggplot(aes(x = !!var)) +
      stat_ecdf(colour = col_palette[[1L]], linewidth = 0.75,
                linetype = "solid")
  } else {
    p <- select(data, !!!vars) |>
      ggplot(aes(x = !!var, color = !!group, ...)) +
      stat_ecdf(linewidth = 0.75, linetype = "solid") +
      scale_color_manual(values = unname(unlist(col_palette)))
  }

  p + coord_cartesian(xlim = xlim) +
    scale_x_continuous(n.breaks = 8L) +
    scale_y_continuous(n.breaks = 6L) +
    labs(x = var, y = bquote(italic(P) ~ (X < x)))
}

#' Plot Densities
#'
#' Plot either grouped or single PDF of continuous variables.
#' @importFrom ggplot2 geom_density scale_color_manual
#' @importFrom ggplot2 scale_fill_manual
#'
#' @noRd
plot_pdf <- function(data, var, group = NULL, xlim = NULL,
                     fill = FALSE, linetype = "solid", ...) {

  var   <- enquo(var)
  group <- enquo(group)
  vars  <- unname(c(var, group, enquos(...)))
  if ( rlang::quo_is_null(group) ) {
    col <- col_palette[[1L]]
    p <- select(data, !!!vars) |>
      ggplot(aes(x = !!var, ...)) +
      geom_density(colour = col, fill = ifelse(fill, col, NA),
                   alpha = ifelse(fill, 0.2,  1),
                   linewidth = 0.75, linetype = linetype)
  } else {
    p <- select(data, !!!vars) |>
      ggplot(aes(x = !!var, color = !!group, ...)) +
      geom_density(if ( fill ) aes(fill = !!group),
                   alpha     = ifelse(fill, 0.2,  1),
                   linewidth = ifelse(fill, 0.25, 0.75),
                   linetype  = linetype) +
      scale_color_manual(values = unname(unlist(col_palette)))
    if ( fill ) {
      p <- p + scale_fill_manual(values = unname(unlist(col_palette)))
    }
  }
  p + coord_cartesian(xlim = xlim) +
    scale_x_continuous(n.breaks = 8L) +
    scale_y_continuous(n.breaks = 6L) +
    labs(y = "Probability Density", x = var)
}
