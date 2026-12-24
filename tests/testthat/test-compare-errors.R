test_that("compare_errors gives one row per pair and measure, on shared documents", {
  lean <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5), leak = 0.6, label = "Leans")
  reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5), leak = 0.05, label = "Reads")
  questions <- questions_with_text(toy_constitutions, constitution_rights, "a constitution")
  answers <- ask_models(questions, list(lean, reads), tempfile(fileext = ".jsonl"), quiet = TRUE)
  out <- compare_errors(answers, toy_constitutions_coding, draws = 100)
  expect_named(out, c("model_a", "model_b", "n_docs", "measure", "difference", "difference_low", "difference_high", "excludes_zero"))
  expect_equal(nrow(out), 4)
  expect_setequal(out$measure, c("false_presence_pct", "false_absence_pct", "discrimination", "threshold"))
  # the difference equals the difference of two_errors() for the same documents
  single <- two_errors(answers, toy_constitutions_coding, draws = 50)
  fp <- setNames(single$false_presence_pct, single$model)
  expect_equal(out$difference[out$measure == "false_presence_pct"], unname(fp[out$model_a[1]] - fp[out$model_b[1]]))
  expect_true(all(out$difference_low <= out$difference & out$difference <= out$difference_high, na.rm = TRUE))
  expect_true(out$excludes_zero[out$measure == "false_presence_pct"])   # the leaking model reports far more absent rights
  vs <- compare_errors(answers, toy_constitutions_coding, against = "Reads", draws = 50)
  expect_true(all(vs$model_b == "Reads"))
  expect_error(compare_errors(answers, toy_constitutions_coding, against = "nobody"), "must be one of")
  expect_error(compare_errors(answers[answers$model == "Leans", ], toy_constitutions_coding), "at least two models")
})

test_that("compare_errors leaves the random seed of the session unchanged", {
  lean <- model_mock(constitution_rights, c(free_expression = 0.9), leak = 0.6, label = "A")
  reads <- model_mock(constitution_rights, c(free_expression = 0.9), leak = 0.05, label = "B")
  answers <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                        list(lean, reads), tempfile(fileext = ".jsonl"), quiet = TRUE)
  set.seed(9); before <- runif(1); set.seed(9)
  compare_errors(answers, toy_constitutions_coding, draws = 50)
  expect_equal(runif(1), before)
})

test_that("two_errors never gives an interval of width zero for the two errors", {
  perfect <- model_mock(constitution_rights, c(free_expression = 0.9), leak = 0, fooled = 0, label = "P")
  answers <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                        perfect, tempfile(fileext = ".jsonl"), quiet = TRUE)
  out <- suppressMessages(two_errors(answers, toy_constitutions_coding, by = "category", draws = 50))
  ok <- !is.na(out$false_presence_pct)
  expect_true(all(out$false_presence_pct_high[ok] > out$false_presence_pct_low[ok]))
  expect_true(all(out$n_absent + out$n_present <= nrow(toy_constitutions)))   # document-category pairs, not answers
})

test_that("two_errors says when it pools very different categories", {
  mock <- model_mock(constitution_rights, c(free_expression = 0.9), leak = 0.3, label = "M")
  answers <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                        mock, tempfile(fileext = ".jsonl"), quiet = TRUE)
  rlang::reset_message_verbosity("absentia_mix")
  expect_message(two_errors(answers, toy_constitutions_coding, draws = 50), "Pooled over")
})
