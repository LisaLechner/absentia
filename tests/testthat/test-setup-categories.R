test_that("categories() returns a checked table", {
  cats <- categories("free_press", "a guarantee of press freedom", heading = "press")
  expect_s3_class(cats, "absentia_categories")
  expect_equal(cats$mention, "press")
  expect_false(cats$placebo)
  expect_output(print(constitution_rights), "8 categories, 1 placebo")
})

test_that("categories() explains what is wrong with its input", {
  expect_error(categories("1st", "x"), "letters, digits")
  expect_error(categories(c("a", "a"), c("x", "y")), "unique")
  expect_error(categories(c("a", "b"), "x"), "non-empty text for each")
  expect_error(categories("a", ""), "non-empty text")
  expect_error(categories("a", "x", heading = "("), "regular expression")
  expect_error(categories(c("a", "b"), c("x", "y"), placebo = c(TRUE, FALSE, TRUE)),
               "length 1 or 2")
})

test_that("a plain data frame works wherever categories are needed", {
  plain <- data.frame(name = "x", definition = "something")
  questions <- questions_without_text(toy_constitutions[1, ], plain, repetitions = 1)
  expect_match(questions$prompt[1], "- x: something", fixed = TRUE)
  expect_error(questions_without_text(toy_constitutions, data.frame(a = 1)), "made with")
})
