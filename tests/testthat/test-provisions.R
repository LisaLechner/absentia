test_that("provisions() checks its input", {
  expect_s3_class(provisions("a", "label a"), "absentia_provisions")
  expect_error(provisions("1a", "x"), "letters, digits")
  expect_error(provisions(c("a", "a"), c("x", "y")), "unique")
  expect_error(provisions(c("a", "b"), "x"), "same length")
  expect_error(provisions("a", "x", pattern = "("), "regular expression")
  expect_error(provisions("a", ""), "non-empty")
})

test_that("plain data frames are accepted where provisions are needed", {
  items <- expectation_items(toy_agreements[1, ], data.frame(name = "x", label = "something"), reps = 1)
  expect_match(items$prompt[1], "- x: something", fixed = TRUE)
  expect_error(expectation_items(toy_agreements, data.frame(a = 1)), "made with")
})
