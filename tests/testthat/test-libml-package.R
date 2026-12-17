
# Testing ----
test_that("`libml_theme()` sets the legend position and aspect ratio", {
  th <- libml_theme()
  expect_s3_class(th, "theme")
  expect_equal(th$legend.position, "top")
  expect_equal(libml_theme(legend_pos = "none")$legend.position, "none")
  expect_null(th$aspect.ratio)
  expect_equal(libml_theme(aspect_ratio = "landscape")$aspect.ratio, 9 / 16)
  expect_equal(libml_theme(aspect_ratio = "profile")$aspect.ratio, 11 / 8.5)
  expect_error(libml_theme(legend_pos = "middle"), "should be one of")
})

test_that("the internal `expand_grid()` keeps the order of `expand.grid()`", {
  g <- expand_grid(list(a = 1:2, b = c("x", "y")))
  expect_s3_class(g, "tbl_df")
  expect_equal(g$a, c(1L, 2L, 1L, 2L))      # first varies fastest
  expect_equal(g$b, c("x", "x", "y", "y"))
})

test_that("`.unique_name()` finds a name that is free", {
  expect_equal(.unique_name("y", c("a", "b")), "y")
  expect_equal(.unique_name("y", c("y", "a")), "y_")
  expect_equal(.unique_name("y", c("y", "y_")), "y__")
})

test_that("`.get_response()` reads the response of a `tr_data`", {
  expect_equal(.get_response(tr_iris), "Species")
  expect_null(.get_response(iris))
})

test_that("`register_s3_method()` registers a method, and checks its input", {
  fn <- function(x, ...) "registered"
  expect_no_error(register_s3_method("libml", "format", "libml_test_class", fn))
  expect_equal(format(structure(1, class = "libml_test_class")), "registered")
  expect_error(register_s3_method(1, "format", "x", fn), "is.character")
  expect_error(register_s3_method("libml", c("a", "b"), "x", fn), "length")
  expect_error(register_s3_method("libml", "format", "x", fun = "not_fn"),
               "is.function")
})
