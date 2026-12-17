
true <- c("cont", "cont", "disease", "disease", "cont", "cont", "disease",
          "cont", "disease", "disease", "disease", "disease", "disease",
          "disease", "cont", "disease", "disease", "cont", "cont", "cont")

pred <- c(0.700711545301601, 0.956837461562827, 0.213352001970634,
          0.661061500199139, 0.923318882007152, 0.795719761401415,
          0.0712125543504953, 0.389407767681405, 0.406451216200367,
          0.659355078125373, 0.423347146715969, 0.320984446210787,
          0.197730733314529, 0.163170094368979, 0.523311075055972,
          0.913478652015328, 0.206772719044238, 0.814283016137779,
          0.0201671982649714, 0.924804413458332)

test_that("`get_max_cutoff()` generates correct scalar", {
  cut  <- get_max_cutoff(true, pred, "disease")
  expect_type(cut, "double")
  expect_length(cut, 1L)
  # The max perpendicular distance is at a specificity of 3 / 9
  #   (3 of the 9 negatives are < cutoff). The cutoff is the *lowest*
  #   prediction that keeps it, so includes 3 of 11 positives.
  #   The result was wrong (0.2067727) as the calculation walked down the
  #   predictions in the *input* order, which is not sorted
  expect_equal(cut, 0.659355078125373)
  expect_equal(mean(pred[true != "disease"] < cut), 3 / 9)
  expect_equal(mean(pred[true == "disease"] >= cut), 3 / 11)
})

test_that("the cutoffs do not depend on the order of the input", {
  set.seed(5)
  idx <- sample(seq_along(true))
  expect_equal(get_max_cutoff(true[idx], pred[idx], "disease"),
               get_max_cutoff(true, pred, "disease"))
  expect_equal(get_spec_cutoff(true[idx], pred[idx], 0.5, "disease"),
               get_spec_cutoff(true, pred, 0.5, "disease"))
})

test_that("`get_spec_cutoff()` returns the lowest cutoff with that specificity", {
  for ( spec in c(0.2, 0.5, 0.8) ) {
    cut <- get_spec_cutoff(true, pred, spec, "disease")
    expect_gte(mean(pred[true != "disease"] < cut), spec - 1e-8)
    # a lower prediction loses specificity
    lower <- max(pred[pred < cut])
    expect_lt(mean(pred[true != "disease"] < lower), spec)
  }
})

test_that("`get_spec_cutoff()` handles the end points of specificity", {
  # specificity 0: everything is positive, so the lowest prediction
  expect_equal(get_spec_cutoff(true, pred, 0, "disease"), min(pred))
  # specificity 1: lowest prediction above all negatives
  expect_equal(get_spec_cutoff(c("b", "b", "a", "a"), c(0.9, 0.8, 0.7, 0.6),
                               1, "b"), 0.8)
  # the highest prediction is a negative: no cutoff has a specificity of 1
  expect_error(
    get_spec_cutoff(c("a", "b", "b"), c(0.9, 0.8, 0.7), 1, "b"),
    "No cutoff has a specificity of 1", fixed = TRUE
  )
})

test_that("`get_spec_cutoff()` checks its input", {
  expect_error(get_spec_cutoff(true, pred[-1L], 0.5, "disease"),
               "equal length")
  expect_error(get_spec_cutoff(true, replace(pred, 1L, NA), 0.5, "disease"),
               "missing values")
  expect_error(get_spec_cutoff(true, pred, 0.5, "other"),
               "`pos_class` must be in `truth`.", fixed = TRUE)
  for ( bad in list(-0.1, 1.1, NA_real_, c(0.2, 0.4), "a") ) {
    expect_error(get_spec_cutoff(true, pred, bad, "disease"),
                 "`spec` must be a single number in [0, 1].", fixed = TRUE)
  }
  expect_error(get_spec_cutoff(rep("disease", 3L), c(0.1, 0.5, 0.9), 0.5,
                               "disease"), "no negative classes")
})
