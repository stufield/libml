#' Calculate Area Under Curve
#'
#' Calculates the area under the curve (AUC).
#'
#' @family auc
#' @inheritParams params
#'
#' @return All return a numeric scalar corresponding to the area under
#'   the curve. For 95% confidence intervals (`ci95 = TRUE`), [calc_emp_auc()]
#'   returns a `list` object with these elements:
#'     \item{auc}{The area under the curve (empirical).}
#'     \item{lower.limit}{lower 95% confidence limit based on standard error AUC.}
#'     \item{upper.limit}{upper 95% confidence limit based on standard error AUC.}
#'
#' @author Stu Field
#' @note [calc_auc()] is designed specifically, and only (!),
#'   for binary 2-class problems.
#'
#' @examples
#' n <- 20
#' withr::with_seed(22, {
#'   true <- sample(c("control", "disease"), n, replace = TRUE)
#'   pred <- runif(n)
#' })
#' calc_auc(true, pred)
#'
#' @export
calc_auc <- function(truth, predicted) {
  stopifnot(
    "`truth` and `predicted` must be of equal length." =
      length(truth) == length(predicted),
    "`truth` and `predicted` cannot have missing values." =
      !anyNA(truth) && !anyNA(predicted)
  )
  if ( !is.factor(truth) ) truth <- as.factor(truth)
  truth <- droplevels(truth)   # unused levels are not classes
  levs <- levels(truth)
  tab  <- table(truth)
  stopifnot("`truth` is not binary." = length(tab) == 2L)  # must be binary
  idx <- lapply(as.factor(levs), function(.x) which(truth == .x))
  auc <- 0.5
  c1  <- 1L
  c2  <- 2L
  n1  <- as.numeric(tab[levs[c1]])
  n2  <- as.numeric(tab[levs[c2]])
  if ( n1 > 0 && n2 > 0 ) {
    r <- rank(c(predicted[idx[[c1]]], predicted[idx[[c2]]]))
    auc <- (sum(r[1:n1]) - n1 * (n1 + 1) / 2) / (n1 * n2)
  }
  max(auc, 1 - auc)
}


#' @describeIn calc_auc
#'   Calculate the _empirical_ AUC, optionally with corresponding 95%
#'   confidence intervals according to the DeLong approach via the standard
#'   error of the AUC estimate. This empirical AUC estimate is calculated via
#'   the trapezoid area at each step along the x-axis of a ROC curve.
#'
#' @param ci95 `logical(1)`. Should DeLong's standard error based confidence
#'   limits be included with the AUC estimate?
#'
#' @seealso [plot_emp_roc()], [roc_xy()]
#' @references DeLong et al. (1988) for the calculation of the Standard Error
#'   of the Area Under the Curve (AUC) and of the difference between two AUCs.
#'
#' @examples
#' # Empirical AUC
#' calc_emp_auc(true, pred, "disease")
#' calc_emp_auc(true, pred, "disease", ci95 = TRUE)  # with CI95
#'
#' @importFrom stats var
#' @export
calc_emp_auc <- function(truth, predicted, pos_class, ci95 = FALSE) {

  stopifnot(
    "`truth` and `predicted` must be of equal length." =
      length(truth) == length(predicted),
    "`truth` and `predicted` cannot have missing values." =
      !anyNA(truth) && !anyNA(predicted)
  )

  auc <- empAUC_cpp(roc_xy(truth, predicted, pos_class))

  if ( ci95 ) {
    pos_vec <- predicted[truth == pos_class]
    neg_vec <- predicted[truth != pos_class]
    n_neg   <- length(neg_vec)
    n_pos   <- length(pos_vec)
    # DeLong placement values: a tie counts for 1/2. Without the 1/2 a tie
    #   counted 0 for a positive and 1 for a negative, which biases the SE
    #   when predictions are tied, e.g. discrete scores or votes
    s_pos   <- vapply(pos_vec, function(.x) {
      mean((neg_vec < .x) + 0.5 * (neg_vec == .x))
    }, double(1L))
    s_neg   <- vapply(neg_vec, function(.x) {
      mean((pos_vec > .x) + 0.5 * (pos_vec == .x))
    }, double(1L))
    auc_sd  <- sqrt(var(s_neg) / n_neg + var(s_pos) / n_pos)
    se      <- 1.959964 * auc_sd
    # an AUC is a probability
    list(auc = auc, lower.limit = max(0, auc - se), upper.limit = min(1, auc + se))
  } else {
    auc
  }
}


#' @describeIn calc_auc
#'   Calculate the AUC according to Margaret Pepe's book.
#'
#' @references [calc_pepe_auc()]: M. Pepe. The Statistical
#'   Evaluation of Medical Tests for Classification and Prediction.
#'
#' @examples
#' # Pepe's AUC
#' calc_pepe_auc(true, pred, "disease")
#'
#' @export
calc_pepe_auc <- function(truth, predicted, pos_class) {
  stopifnot(
    "`truth` and `predicted` must be of equal length." =
      length(truth) == length(predicted),
    "`truth` and `predicted` cannot have missing values." =
      !anyNA(truth) && !anyNA(predicted),
    "`pos_class` must be in `truth`." = pos_class %in% truth,
    "`truth` must have a negative class." = !all(truth == pos_class)
  )
  pos_vec <- predicted[truth == pos_class]
  neg_vec <- predicted[truth != pos_class]
  # for each positive: the negatives it ranks above, ties count 1/2
  wins <- vapply(pos_vec, function(.x) {
    sum(.x > neg_vec) + 0.5 * sum(.x == neg_vec)
  }, double(1L))
  sum(wins) / length(pos_vec) / length(neg_vec)
}


#' @describeIn calc_auc
#'   Bootstrapped confidence intervals for the 95% limits are calculated via
#'   _empirical_ bootstrap iterations and using Pepe's AUC calculation.
#'
#' @inheritParams params
#' @author Stu Field
#' @seealso [replicate()], [plot_emp_roc()]
#'
#' @return A list containing bootstrap intervals based on the number
#'   of bootstraps performed:
#'     \item{auc}{The raw Pepe AUC estimate from original data.}
#'     \item{lower.limit}{The lower CI95 of the estimate.}
#'     \item{upper.limit}{The upper CI95 of the estimate.}
#'
#' @examples
#' # bootstrapped AUC
#' calc_boot_auc(true, pred, "disease")
#' calc_boot_auc(true, pred, "disease", nboot = 100, r_seed = 100)  # reproducible
#' @importFrom stats quantile
#' @importFrom withr with_seed
#' @export
calc_boot_auc <- function(truth, predicted, pos_class,
                          nboot = 1000, r_seed = sample(1000, 1)) {
  stopifnot(
    "`nboot` must be a single whole number >= 1." =
      is.numeric(nboot) && length(nboot) == 1L && !is.na(nboot) &&
        nboot >= 1 && nboot == round(nboot)
  )
  est <- calc_pepe_auc(truth, predicted, pos_class)   # empirical AUC estimate
  # bench::mark(
  #   emp  = calc_emp_auc(truth, predicted, pos_class),
  #   pepe = calc_pepe_auc(truth, predicted, pos_class)
  # )
  .data <- data.frame(truth = truth, predicted = predicted)
  boots <- with_seed(r_seed, {
    replicate(nboot, sample(seq_len(nrow(.data)), replace = TRUE), simplify = FALSE)
  })
  boot_pop <- vapply(boots, function(.x) { # iterate AUC over boots
      df <- .data[.x, ]
      # a bootstrap sample can have only 1 class (small `n`, or a rare class)
      if ( length(unique(df$truth == pos_class)) < 2L ) {
        return(NA_real_)
      }
      # Pepe's AUC is MUCH faster than empirical AUC
      calc_pepe_auc(df$truth, df$predicted, pos_class = pos_class)
    }, FUN.VALUE = 0.1)
  if ( anyNA(boot_pop) ) {
    warning(
      "Dropped ", value(sum(is.na(boot_pop))), " of ", value(nboot),
      " bootstrap samples that had only 1 class.", call. = FALSE
    )
  }
  ci95 <- quantile(boot_pop, probs = c(0.025, 0.975), names = FALSE,
                   na.rm = TRUE) # CI95
  list(auc = est, lower.limit = ci95[1L], upper.limit = ci95[2L])
}
