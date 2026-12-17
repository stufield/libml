#' Get Distance Cutoffs
#'
#' For given true class names and predictions, calculate the maximal
#'   perpendicular distance to the unit line, its corresponding
#'   specificity, then the cutoff corresponding to that specificity.
#'
#' @name get-cutoffs
#'
#' @inheritParams params
#'
#' @return [get_max_cutoff()]: a numeric cutoff representing
#'   the operating point at the maximal perpendicular distance
#'   from the unit line.
#'
#' @author Stu Field
#' @seealso [calc_roc_perpendicular()], [roc_xy()]
#'
#' @examples
#' n <- 20
#' withr::with_seed(122, {
#'   true <- sample(c("control", "disease"), n, replace = TRUE)
#'   pred <- runif(n)
#' })
#' get_max_cutoff(true, pred, "disease")
#'
#' @export
get_max_cutoff <- function(truth, predicted, pos_class) {
  xy <- roc_xy(truth, predicted, pos_class)   # ROC c(x,y) for `points()`
  perp_dist <- apply(xy, 1, calc_roc_perpendicular)
  spec <- 1 - xy[, "x"]
  max_spec <- spec[which.max(perp_dist)]     # specificity at max perp
  get_spec_cutoff(truth, predicted, spec = max_spec, pos_class)
}

#' Get Cutoff for a Given Specificity
#'
#' For a given specificity, calculate the corresponding
#' cutoff (operating point) from a set of predictions.
#'
#' @rdname get-cutoffs
#'
#' @param spec `numeric(1)`. The desired specificity.
#'
#' @return [get_spec_cutoff()]: a numeric cutoff representing
#'   the operating point for a given specificity.
#'
#' @examples
#' # via specificity
#' get_spec_cutoff(true, pred, 0.4, "disease")
#' @export
get_spec_cutoff <- function(truth, predicted, spec, pos_class) {
  stopifnot(
    "`truth` and `predicted` must be of equal length." =
      length(truth) == length(predicted),
    "`truth` and `predicted` cannot have missing values." =
      !anyNA(truth) && !anyNA(predicted),
    "`pos_class` must be in `truth`." = pos_class %in% truth,
    "`spec` must be a single number in [0, 1]." =
      is.numeric(spec) && length(spec) == 1L && !is.na(spec) &&
        spec >= 0 && spec <= 1
  )
  n_neg <- sum(truth != pos_class)
  if ( n_neg == 0L ) {
    stop("There are no negative classes in `truth`.", call. = FALSE)
  }
  tol <- .Machine$double.eps^0.5 # fix underflow

  # walk down the predictions from the highest: the specificity is lost
  #   (1 - fp / n_neg) as each negative class is included as a "positive"
  #   this *requires* the order, so do not assume the input is sorted
  ord      <- order(predicted, decreasing = TRUE)
  pred_ord <- predicted[ord]
  spec_i   <- 1 - cumsum(truth[ord] != pos_class) / n_neg
  below    <- which(spec_i - spec < -tol)

  if ( length(below) == 0L ) {
    # specificity is never lost; the lowest prediction is the cutoff
    return(pred_ord[length(pred_ord)])
  }
  if ( below[1L] == 1L ) {
    stop(
      "No cutoff has a specificity of ", value(spec), ": the highest ",
      "prediction is a negative class. Please check predicted values.",
      call. = FALSE
    )
  }
  pred_ord[below[1L] - 1L]
}
