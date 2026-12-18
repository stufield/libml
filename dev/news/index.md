# Changelog

## libml (development version)

### Bug fixes

- [`predict()`](https://rdrr.io/r/stats/predict.html) for `libml_nb` was
  an error (“missing value where TRUE/FALSE needed”) for a value far
  from the mean of both classes (e.g. an outlier, or a new sample on
  another scale), and gave `NaN` for many features. The density of such
  a value is 0 in each class, so its log is `-Inf` and the check for
  features with an excessive influence had `-Inf / -Inf`. The posterior
  is now calculated from the log of the densities (`dnorm(log = TRUE)`),
  with the maximum subtracted before
  [`exp()`](https://rdrr.io/r/base/Log.html), and a ratio of `NaN` is
  not a bias. The result is the same for values near the data.

## libml 0.1.0

### Breaking changes

No function is removed or renamed, and no signature changes. These calls
used to run (or gave a wrong result) and now give an error or a
different result:

| Call | Before | Now |
|----|----|----|
| `create_train(classes = )` with the same 2 labels in another order | Renamed the levels by position: the samples of one class got the label of the other (`rev(classes)`) | Only re-orders the levels; labels that only partly match, or a `group_var` that is not 2 groups, are errors |
| [`get_spec_cutoff()`](https://stufield.github.io/libml/dev/reference/get-cutoffs.md) and [`get_max_cutoff()`](https://stufield.github.io/libml/dev/reference/get-cutoffs.md) with unsorted input | An arbitrary prediction (the walk assumed sorted input) | The correct cutoff; `spec = 0` is the lowest prediction; a top negative with `spec = 1` is an error |
| `calc_emp_auc(ci95 = TRUE)` with tied predictions | Ties counted 0 for positives and 1 for negatives; limits could be above 1 | DeLong ties (1/2), as `pROC::ci.auc()`; limits are in \[0, 1\] |
| [`calc_auc()`](https://stufield.github.io/libml/dev/reference/calc_auc.md), [`calc_emp_auc()`](https://stufield.github.io/libml/dev/reference/calc_auc.md), [`calc_pepe_auc()`](https://stufield.github.io/libml/dev/reference/calc_auc.md), [`roc_xy()`](https://stufield.github.io/libml/dev/reference/roc_xy.md), [`calc_confusion()`](https://stufield.github.io/libml/dev/reference/calc_confusion.md) with `NA` or different lengths | A wrong result with no message | Error |
| [`select_features()`](https://stufield.github.io/libml/dev/reference/select_features.md) with a missing model feature | Dropped the feature silently | Error that lists the missing features |
| [`calc_predictions()`](https://stufield.github.io/helpr/reference/s3-generics.html) for `libml_nb` and `randomForest` with 3 or more classes | Error “Non-binary classification model detected” | The class with the maximum probability |
| [`fit_nb()`](https://stufield.github.io/libml/dev/reference/fit_nb.md) with a factor `y` with an unused level | Wrong classes in [`predict()`](https://rdrr.io/r/stats/predict.html), with no message | The unused level is dropped |
| `create_roc_data(do.ci = TRUE)` with a numeric `pos_class` | CI95 used the count of the wrong class; `pos_class = 0` failed | Counts by name |
| `filter_roc_data(method = "value")` with `0` or `1` | Every row below 0.5 matched `0` | Exact match |
| [`fit_logistic()`](https://stufield.github.io/libml/dev/reference/fit_logistic.md) or [`fit_gbm()`](https://stufield.github.io/libml/dev/reference/fit_gbm.md) with a feature named `y` | The feature was overwritten by the response | The response takes a free name |
| [`stripLMC()`](https://stufield.github.io/libml/dev/reference/stripLMC.md) of `lm` or `glm` | `fitted.values` kept | `fitted.values` stripped |
| `fit_logistic(strip = TRUE)` for a data frame or a matrix | Ignored | Honored |
| `kfold_cv(k = 1)` | Error “missing value where TRUE/FALSE needed” | Error that gives the range of `k` |
| [`calc_boot_auc()`](https://stufield.github.io/libml/dev/reference/calc_auc.md) and [`plot_boot_roc()`](https://stufield.github.io/libml/dev/reference/plot_boot_roc.md) with a bootstrap sample of 1 class | Error | Dropped, with a warning |
| `plot_manhattan(type = "log2fc", as_pvalue = TRUE)` | An empty plot (all `NA`) | Error |
| [`calc_univariate()`](https://stufield.github.io/libml/dev/reference/calc_univariate.md) with a missing `var`, or no numeric feature | An unclear error from `map()` | A clear error |

### Bug fixes

- [`create_train()`](https://stufield.github.io/libml/dev/reference/create_train.md)
  renamed the levels of the group by position when `classes` had the
  same labels in another order. For the `classes = rev(classes)` of the
  docs, the `setosa` rows were labeled `versicolor`. The unit tests only
  checked the counts (50 and 50), so it was not seen. It is now only a
  re-order, and 2 new labels still rename.
- [`get_spec_cutoff()`](https://stufield.github.io/libml/dev/reference/get-cutoffs.md)
  walked down the classes in the order given, as if sorted by decreasing
  prediction.
  [`get_max_cutoff()`](https://stufield.github.io/libml/dev/reference/get-cutoffs.md)
  and the docs example gave an arbitrary prediction as cutoff (0.207 in
  place of 0.659).
- `calc_emp_auc(ci95 = TRUE)` did not count ties as 1/2 in the DeLong
  placement values, so the limits were wrong when predictions are tied
  (checked against `pROC::ci.auc()`). The limits are in \[0, 1\].
- [`calc_predictions()`](https://stufield.github.io/helpr/reference/s3-generics.html)
  for `libml_nb` and `randomForest` called
  [`get_pos_class()`](https://stufield.github.io/helpr/reference/s3-generics.html)
  (binary only) before the code for 3 or more classes, so that code was
  never reached.
- [`stripLMC()`](https://stufield.github.io/libml/dev/reference/stripLMC.md)
  set `x$fitted`, a new element, in place of `fitted.values`. The docs
  now list what is stripped.
  [`fit_logistic()`](https://stufield.github.io/libml/dev/reference/fit_logistic.md)
  ignored `strip` for data frames and matrices.
- [`fit_nb()`](https://stufield.github.io/libml/dev/reference/fit_nb.md)
  with an unused factor level made the tables and the levels differ, and
  [`predict()`](https://rdrr.io/r/stats/predict.html) gave the wrong
  classes with no message.
- [`select_features()`](https://stufield.github.io/libml/dev/reference/select_features.md)
  dropped a missing model feature silently, in place of the documented
  error.
- [`create_roc_data()`](https://stufield.github.io/libml/dev/reference/create_roc_data.md)
  took the class counts by index, so a numeric `pos_class` (e.g. `1`)
  used the count of the other class for the CI95, and `0` failed.
- [`filter_roc_data()`](https://stufield.github.io/libml/dev/reference/create_roc_data.md)
  rounded a whole number `value` to tens, so `0` matched every row with
  a value below 0.5.
- [`fit_logistic()`](https://stufield.github.io/libml/dev/reference/fit_logistic.md)
  and
  [`fit_gbm()`](https://stufield.github.io/libml/dev/reference/fit_gbm.md)
  overwrote a feature named `y` with the response.
  [`fit_gbm()`](https://stufield.github.io/libml/dev/reference/fit_gbm.md)
  with a formula and a character response had no `levels` for
  [`calc_predictions()`](https://stufield.github.io/helpr/reference/s3-generics.html).
- [`add_ss_box()`](https://stufield.github.io/libml/dev/reference/add_ss_box.md)
  called [`graphics::par()`](https://rdrr.io/r/graphics/par.html), which
  opened a graphics device and wrote `Rplots.pdf` in the working
  directory from every
  [`plot_emp_roc()`](https://stufield.github.io/libml/dev/reference/plot_emp_roc.md)
  when not interactive. The left and right sides of the box were
  swapped.
- `plot_manhattan(as_pvalue = TRUE)` tested for a `type` that does not
  exist (“median”), so it did not stop for log2FC, which has no
  p-values. The debug labels of
  [`plot_emp_roc()`](https://stufield.github.io/libml/dev/reference/plot_emp_roc.md)
  were on the specificity, not the sensitivity.
- [`plot_boot_roc()`](https://stufield.github.io/libml/dev/reference/plot_boot_roc.md)
  dropped a 0 index from `detect_index()` when many bootstrap AUCs were
  tied, and failed if a fit did not converge. It and
  [`geom_rocfit()`](https://stufield.github.io/libml/dev/reference/geom_roc.md)
  give a clear error for the second case.
- The deprecated `size` of
  [`geom_abline()`](https://ggplot2.tidyverse.org/reference/geom_abline.html),
  [`geom_hline()`](https://ggplot2.tidyverse.org/reference/geom_abline.html)
  and
  [`element_line()`](https://ggplot2.tidyverse.org/reference/element.html)
  is `linewidth`.

### Input checks

- [`calc_auc()`](https://stufield.github.io/libml/dev/reference/calc_auc.md),
  [`calc_emp_auc()`](https://stufield.github.io/libml/dev/reference/calc_auc.md),
  [`calc_pepe_auc()`](https://stufield.github.io/libml/dev/reference/calc_auc.md),
  [`roc_xy()`](https://stufield.github.io/libml/dev/reference/roc_xy.md)
  and
  [`calc_confusion()`](https://stufield.github.io/libml/dev/reference/calc_confusion.md)
  stop for `NA`; the first three also for different lengths.
  [`calc_auc()`](https://stufield.github.io/libml/dev/reference/calc_auc.md)
  ignores unused factor levels, and
  [`calc_confusion()`](https://stufield.github.io/libml/dev/reference/calc_confusion.md)
  takes a double or logical `truth`.
- [`calc_pepe_auc()`](https://stufield.github.io/libml/dev/reference/calc_auc.md)
  stops if there is no negative class (it was `NaN`).
  [`calc_boot_auc()`](https://stufield.github.io/libml/dev/reference/calc_auc.md)
  checks `nboot`, and drops the bootstrap samples with 1 class with a
  warning (it stopped).
- [`get_spec_cutoff()`](https://stufield.github.io/libml/dev/reference/get-cutoffs.md)
  checks its input, and
  [`kfold_cv()`](https://stufield.github.io/libml/dev/reference/kfold_cv.md)
  requires `k >= 2`.
- [`predict()`](https://rdrr.io/r/stats/predict.html) for `libml_nb`
  lists the model features that are not in `newdata` (it was an unclear
  message about numeric features).
- [`calc_univariate()`](https://stufield.github.io/libml/dev/reference/calc_univariate.md)
  checks that `var` is a column of the data, and that there are numeric
  features.

### Dependencies

- **purrr** is moved from `Imports` to `Suggests` (a vignette uses it);
  `map()` and `detect_index()` are
  [`lapply()`](https://rdrr.io/r/base/lapply.html) and
  [`which()`](https://rdrr.io/r/base/which.html).

### Tests

- Coverage of the unit tests is 98%, from 50%.
  [`calc_univariate()`](https://stufield.github.io/libml/dev/reference/calc_univariate.md),
  the plot functions,
  [`stripLMC()`](https://stufield.github.io/libml/dev/reference/stripLMC.md),
  [`select_features()`](https://stufield.github.io/libml/dev/reference/select_features.md),
  [`add_ss_box()`](https://stufield.github.io/libml/dev/reference/add_ss_box.md)
  and the C++ ROC functions had no tests. The plots are checked from the
  data and layers of the `ggplot`, not from images.

## libml 0.0.1 🎉

- Initial release! 🥳
  - this is `v0.0.1` tagged and released
