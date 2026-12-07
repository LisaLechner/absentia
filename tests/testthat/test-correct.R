test_that("the Rogan-Gladen correction recovers a known share", {
  # 40% present; 20% false presences, 10% false absences: 0.4 * 0.9 + 0.6 * 0.2 = 0.48 observed
  expect_equal(absentia:::rogan_gladen(0.48, 0.2, 0.1), 0.4)
  expect_equal(absentia:::rogan_gladen(0.1, 0.2, 0.1), 0)            # kept within [0, 1]
  expect_true(is.na(absentia:::rogan_gladen(0.5, 0.6, 0.5)))         # no better than chance
})

test_that("correct_shares and correct_coding return one row per pair and stay in range", {
  run <- toy_run(leak = 0.4)
  removals <- test_removals(run$answers, removal_truth(run$test))
  coding <- run$answers[is.na(run$answers$version) | run$answers$version == "original", ]

  shares <- suppressWarnings(correct_shares(coding, removals, draws = 50))
  expect_named(shares, c("model", "category", "n_docs", "observed_pct", "corrected_pct",
                         "corrected_low", "corrected_high", "false_presence_pct",
                         "false_absence_pct"))
  expect_equal(nrow(shares), nrow(constitution_rights))
  expect_true(all(shares$n_docs == nrow(toy_constitutions)))
  ok <- !is.na(shares$corrected_pct)
  expect_true(all(shares$corrected_pct[ok] >= 0 & shares$corrected_pct[ok] <= 100))
  expect_true(all(shares$corrected_low[ok] <= shares$corrected_high[ok]))

  coded <- correct_coding(coding, removals)
  expect_equal(nrow(coded), nrow(toy_constitutions) * nrow(constitution_rights))
  expect_true(all(coded$prob_present >= 0 & coded$prob_present <= 1, na.rm = TRUE))
  expect_type(coded$expected, "logical")
})

test_that("without answers without the text, the rates are not split by expectation", {
  run <- toy_run(leak = 0.4)
  removals <- test_removals(run$answers, removal_truth(run$test))
  with_text_only <- run$answers[run$answers$version %in% "original", ]
  expect_message(coded <- correct_coding(with_text_only, removals), "not split by expectation")
  expect_true(all(is.na(coded$expected)))
})

test_that("the correction refuses models the test does not cover", {
  run <- toy_run(leak = 0.4)
  removals <- test_removals(run$answers, removal_truth(run$test))
  other <- run$answers
  other$model <- "another model"
  expect_error(correct_coding(other, removals), "no answers from")
})
