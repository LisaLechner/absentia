test_that("correct_with_sample recovers the true share when every document is in the sample", {
  mock <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5), leak = 0.7, label = "M")
  coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                       mock, tempfile(fileext = ".jsonl"), quiet = TRUE)
  out <- correct_with_sample(coding, toy_constitutions_coding)
  truth <- tapply(toy_constitutions_coding$present, toy_constitutions_coding$category, mean)
  expect_equal(out$corrected_pct, as.vector(100 * truth[out$category]))
  expect_true(all(out$corrected_low == out$corrected_high))  # no sampling error left
  expect_true(all(c("model_pct", "sample_pct", "false_presence_pct", "false_absence_pct") %in% names(out)))
})

test_that("correct_with_sample gives intervals for a sample and checks its input", {
  mock <- model_mock(constitution_rights, c(free_expression = 0.9), leak = 0.1, label = "M")
  coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                       mock, tempfile(fileext = ".jsonl"), quiet = TRUE)
  hand <- toy_constitutions_coding[toy_constitutions_coding$doc %in% toy_constitutions$id[1:10], ]
  out <- correct_with_sample(coding, hand)
  expect_true(all(out$n_sample == 10))
  expect_true(all(out$corrected_low <= out$corrected_pct & out$corrected_pct <= out$corrected_high))
  expect_error(correct_with_sample(coding, data.frame(doc = "x", category = "y", present = TRUE)))
  expect_error(correct_with_sample(coding, hand, level = 2))
})
