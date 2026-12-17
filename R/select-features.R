#' Select Model Features
#'
#' Subsets a data frame to only the model predictor
#'   variables (columns), aka the "model frame", for
#'   a given a *model*. Similar to [model.frame()],
#'   except a *model* is passed rather than a *formula*.
#'
#' @param model A model with an S3 [get_model_features()] method. See description
#'   in [helpr::get_model_features()].
#' @param .data A `data.frame`, typically containing a test data
#'   of samples to to subset down to the minimal set of features.
#'
#' @return A `data.frame`-like object (depending on
#'   class of `.data`) subset to only the variables/features
#'   contained in the `model`.
#' @author Stu Field
#'
#' @examples
#' # set up training and test data:
#' idx   <- sample.int(nrow(tr_iris), size = 90L)
#' train <- tr_iris[idx, ]
#' test  <- tibble::as_tibble(tr_iris[-idx, ])
#'
#' lr <- fit_logistic(train)
#' select_features(lr, train)
#'
#' select_features(lr, test)
#'
#' \dontrun{
#'   select_features(lr, test[, -2L]) # throws error; missing feature
#' }
#'
#' # Generalized Boosted Regression Model
#' gb <- fit_gbm(Species ~ ., data = train)
#' select_features(gb, test)
#'
#' # Support Vector Machines
#' sm <- e1071::svm(Species ~ ., data = train, probability = TRUE)
#' select_features(sm, test)
#'
#' # KKNN
#' # note: test data passed during fitting
#' kknn <- fit_kknn(Species ~ ., train = train, test = test, k_neighbors = 10)
#' select_features(kknn, test)
#' @importFrom tibble as_tibble
#' @export
select_features <- function(model, .data) {
  ft <- get_model_features(model)

  if ( any(!ft %in% names(.data)) ) {
    # A model term can wrap a column, e.g. `log10(feat)`: match each term
    #   that is not a column to the columns whose name is in the term.
    #   A term with no column is an error. The previous version kept only
    #   the columns that matched, so a missing feature was dropped silently.
    hits <- lapply(ft, function(.f) {
      if ( .f %in% names(.data) ) {
        .f
      } else {
        names(.data)[vapply(names(.data), grepl, NA, x = .f, fixed = TRUE)]
      }
    })
    if ( any(lengths(hits) == 0L) ) {
      stop(
        "There are missing model features in data set.\n",
        "Please check the column names and compare to those in the model.\n",
        "Missing: ", value(ft[lengths(hits) == 0L]), call. = FALSE
      )
    }
    ft <- names(.data)[names(.data) %in% unlist(hits)]  # data order
  }

  if ( any(!ft %in% names(.data)) ) {
    stop(
      "There are missing model features in data set.\n",
      "Please check the column names and compare to those in the model.",
      call. = FALSE
    )
  }
  if ( inherits(.data, "grouped_df") ) {
    # don't care about groupings; avoids warning()
    if ( inherits(.data, "tbl_df") ) {
      .data <- as_tibble(.data)
    } else {
      .data <- data.frame(.data)
    }
  }
  .data[, ft, drop = FALSE]
}
