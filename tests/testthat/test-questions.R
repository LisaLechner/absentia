test_that("questions without text: one per document, wording and repetition", {
  q <- questions_without_text(toy_constitutions, constitution_rights, repetitions = 2)
  expect_equal(nrow(q), nrow(toy_constitutions) * 2 * 2)
  expect_false(anyDuplicated(q$question_id) > 0)
  expect_true(all(q$condition == "without_text"))
  expect_false(any(grepl("<text>", q$prompt, fixed = TRUE)))
  expect_match(q$prompt[1], "Consider the constitution of the Republic of Arland", fixed = TRUE)
})

test_that("questions with text carry the text and its version", {
  test <- make_removal_test(toy_constitutions[1, ], constitution_rights)
  q <- questions_with_text(test, constitution_rights, "a national constitution",
                           wordings = "lacks")
  expect_equal(nrow(q), nrow(test))
  expect_true(all(grepl("<text>", q$prompt, fixed = TRUE)))
  expect_setequal(q$version, test$version)
  with_evidence <- questions_with_text(test[1, ], constitution_rights, "a constitution",
                                       evidence = TRUE)
  expect_match(with_evidence$prompt[1], "quote the passage", fixed = TRUE)
})

test_that("question builders explain what is wrong with their input", {
  expect_error(questions_without_text(toy_constitutions, constitution_rights, repetitions = 0),
               "whole number")
  expect_error(questions_without_text(toy_constitutions, constitution_rights, wordings = "maybe"),
               "contains")
  expect_error(questions_without_text(data.frame(id = 1), constitution_rights), "description")
  twice <- rbind(toy_constitutions[1, ], toy_constitutions[1, ])
  expect_error(questions_without_text(twice, constitution_rights), "unique")
  expect_error(questions_with_text(toy_constitutions, constitution_rights, c("a", "b")),
               "single, non-empty string")
})

test_that("estimate_cost counts calls, tokens and money", {
  q <- questions_without_text(toy_constitutions, constitution_rights, repetitions = 1)
  cost <- estimate_cost(q, models = 2, price_input = 1, price_output = 1)
  expect_equal(cost$calls, nrow(q) * 2)
  expect_gt(cost$cost_usd, 0)
  expect_true(is.na(estimate_cost(q)$cost_usd))
  mock <- model_mock(constitution_rights, common_beliefs())
  expect_equal(estimate_cost(q, mock)$calls, nrow(q))
  expect_equal(estimate_cost(q, list(mock, mock))$calls, 2 * nrow(q))
})
