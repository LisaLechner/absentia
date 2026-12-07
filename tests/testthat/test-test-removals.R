test_that("test_removals finds the leak of a model that fills in what it expects", {
  run <- toy_run(leak = 0.8)
  removals <- test_removals(run$answers, removal_truth(run$test))
  expect_s3_class(removals, "absentia_removals")
  expect_gt(removals$error_rates$false_presence_pct, 20)
  expect_lt(removals$error_rates$false_absence_pct, 15)
  expect_gt(removals$leak$extra_errors_when_expected, 0)
  expect_gt(removals$leak$errors_follow_expectations, 0)
  expect_output(print(removals), "false_presence_pct")
})

test_that("a model that reads perfectly shows no false presences", {
  run <- toy_run(leak = 0)
  removals <- test_removals(run$answers, removal_truth(run$test))
  expect_equal(removals$error_rates$false_presence_pct, 0)
})

test_that("a coding of unedited documents works as truth too", {
  run <- toy_run()
  originals <- run$answers[is.na(run$answers$version) | run$answers$version == "original", ]
  removals <- test_removals(originals, toy_constitutions_coding)
  expect_equal(nrow(removals$error_rates), 1)
  nowhere <- data.frame(doc = "nowhere", category = "x", present = TRUE)
  expect_error(test_removals(run$answers, nowhere), "match")
  expect_error(test_removals(run$answers, removal_truth(run$test), threshold = 120),
               "between 0 and 100")
})

test_that("the figures are ggplot objects, with one scale for all panels", {
  skip_if_not_installed("ggplot2")
  run <- toy_run()
  expectations <- compare_expectations(run$answers, toy_constitutions_coding, constitution_rights)
  expect_s3_class(plot_expectations(expectations), "ggplot")
  removals <- test_removals(run$answers, removal_truth(run$test))
  expect_s3_class(plot_categories(removals, min_n = 1), "ggplot")
  expect_s3_class(plot_categories(removals, expectations, min_n = 1), "ggplot")
  expect_error(plot_expectations(list()), "compare_expectations")
  expect_error(plot_categories(removals, min_n = 1000), "min_n")
})

test_that("category labels in the figures are readable and kept apart", {
  expect_equal(absentia:::readable_category(c("free_press", "space_travel"), c(FALSE, TRUE)),
               c("Free press", "Space travel (placebo)"))
  expect_equal(absentia:::readable_category(c("a_b", "c_d")), c("A b", "C d"))
})
