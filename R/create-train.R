#' Create a Training Data Object
#'
#' Generate a training data set from a original parent data set
#'   typically via some subset of the original parent. Final groups
#'   *must* be binary, and generate a 2 factor level "response"
#'   column used in many downstream statistical testing functions.
#'
#' When specifying filtering variables, the factor levels
#'   will be ordered *alphabetically* in the resulting "response"
#'   variable unless ordering is specified by the `classes`
#'   argument. This is important, for example, when performing
#'   repeated univariate statistics where \eqn{class2 - class1},
#'   i.e. the positive class is 2!
#'
#' @param data A `data.frame` used to create a training data set.
#' @param ... Arguments passed to [filter()] used to subset *rows*.
#'   If passing to the S3 plot method for `tr_data` class objects,
#'   additional arguments are passed to S3 plotting routines.
#' @param group_var `character(1)`. Can be quoted or unquoted.
#'   Must be a column name of `data`.
#' @param classes Either `NULL`, where no factor conversion will be
#'   performed (default), or a string `character(2)` indicating *first*
#'   and *second* class labels respectively. If these are the same 2
#'   labels as in the data, only the order of the levels changes. If both
#'   are new labels, the groups are renamed by position (alphabetical order
#'   of the original labels). Labels that only partly match are an error.
#'   See the Details section for more information about factor levels.
#'
#' @return A `tibble` with an additional `tr_data` class.
#'   This object contains the subset training data with a
#'   additional attributes about the groupings and the
#'   "response" variable.
#'
#' @author Stu Field
#' @seealso [dplyr::filter()]
#'
#' @examples
#' # New "tr_data" object with default factor levels
#' classes <- c("setosa", "versicolor")
#' tr <- create_train(iris, Species %in% classes, group_var = Species)
#' tr
#'
#' # Getting Variables
#' attr(tr, "response_var")
#'
#' attr(tr, "class_labels")
#'
#' attr(tr, "counts")
#'
#' # with re-naming factors
#' tr2 <- create_train(iris, Species %in% classes,
#'                     group_var = Species, classes = rev(classes))
#' tr2
#' @importFrom stats setNames
#' @export
create_train <- function(data, ..., group_var, classes = NULL) {

  if ( is.tr_data(data) ) {
    warning(
      "This object is already a `tr_data` class object.",
      call. = FALSE
    )
    return(data)
  }

  gr_sym <- as.name(substitute(group_var))
  var    <- as.character(substitute(group_var))
  if ( identical(var, "") ) {
    stop("The `group_var` param must be passed.", call. = FALSE)
  }
  nms   <- names(attributes(data))         # remember atts order
  tdata <- dplyr::filter(data, ...) |> droplevels()
  tdata <- dplyr::arrange(tdata, !!gr_sym) # order by response
  tdata[[var]] <- factor(tdata[[var]])
  levs  <- levels(tdata[[var]])

  if ( !is.null(classes) ) {
    stopifnot("`classes` param must be `character(2)`." =
                length(classes) == 2L && is.character(classes))
    if ( length(levs) != 2L ) {
      stop(
        "The `group_var` must have exactly 2 groups when `classes =` is ",
        "passed. Found: ", value(levs), call. = FALSE
      )
    }
    if ( setequal(classes, levs) ) {
      # same labels: only the *order* of the levels changes
      # `levels<-` would *rename* by position, i.e. mislabel the samples
      tdata[[var]] <- factor(tdata[[var]], levels = classes)
    } else if ( any(classes %in% levs) ) {
      stop(
        "The `classes =` argument only partly matches the groups in ",
        value(var), ": ", value(levs), ".\n",
        "Pass the same 2 labels (to re-order), or 2 new labels (to rename).",
        call. = FALSE
      )
    } else {
      levels(tdata[[var]]) <- classes   # new labels, renamed by position
    }
    levs <- classes
  }

  tdata    <- tibble::as_tibble(tdata)
  resp_vec <- tdata[[var]]

  if ( !is.null(classes) &&
       !isTRUE(all.equal(sort(unique(as.character(resp_vec))), levs)) ) {
    signal_todo(
      "Note: Class order is non-alphabetic:",
      value(paste(levs, collapse = " > "))
    )
  }

  tbl <- c(table(resp_vec))
  attributes(tdata) <- attributes(tdata)[nms] # orig order atts
  attr(tdata, "response_var") <- var
  attr(tdata, "is_factor")    <- is.factor(resp_vec)
  attr(tdata, "counts")       <- tbl
  attr(tdata, "class_labels") <- names(tbl)
  attr(tdata, "n_groups")     <- length(tbl)
  structure(tdata, class = c("tr_data", "tbl_df", "tbl", "data.frame"))
}


#' Test for Training Data objects
#'
#' [is.tr_data()] checks whether an object
#'   is a `tr_data` class object.
#'
#' @rdname create_train
#'
#' @return Logical. Whether `data` inherits from class `tr_data`.
#'
#' @export
is.tr_data <- function(data) {
  inherits(data, "tr_data")
}

#' @noRd
#' @export
print.tr_data <- function(x, ...) {
  signal_rule("Training Data Object", lty = "double", line_col = "green")
  key <- c("response", "class labels", "counts", "factor", "n") |> pad(15)
  value <- list(response = .get_response(x),
                classes  = value(attr(x, "class_labels")),
                counts   = sprintf("[%s]", value(attr(x, "counts"))),
                factor   = attr(x, "is_factor"),
                n        = attr(x, "n_groups"))
  liter(key, value, function(.x, .y) {
    writeLines(paste(add_style$red(symbl$bullet), .x, .y))
  })
  signal_rule(line_col = "blue")
  NextMethod()
  invisible(x)
}

#' @describeIn create_train
#'   Plots a CDF, and optionally an accompanying smoothed PDF
#'   for a specific feature in a "tr_data" object.
#'
#' @param x A `tr_data` object.
#'
#' @param ft The naked string name of a column in `x`
#'   containing values to generate either CDFs or PDFs.
#'
#' @param log `logical(1)`. Should values of `ft` be log10-transformed?
#'
#' @param density `logical(1)`. Should smoothed densities PDF be plotted?
#'
#' @examples
#' # S3 plot method
#' # "Sepal.Length"  # random feature
#' plot(tr, Sepal.Length)
#'
#' plot(tr, Sepal.Length, log = TRUE)   # log10-transform
#'
#' plot(tr, Sepal.Length, density = TRUE)
#'
#' plot(tr, Sepal.Length, density = TRUE, fill = TRUE)
#' @importFrom rlang := enquo
#' @export
plot.tr_data <- function(x, ft, density = FALSE, log = FALSE, ...) {
  ft <- enquo(ft)
  gr <- str2lang(attr(x, "response_var"))
  if ( log ) {
    x <- mutate(x, !!ft := log10(!!ft))
  }
  if ( density ) {
    p_fun <- plot_pdf
  } else {
    p_fun <- plot_cdf
  }
  x |>
    p_fun(!!ft, group = !!gr, ...)
}
