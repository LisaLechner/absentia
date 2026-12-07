test_that("expectation items: one per document, wording and repeat", {
  it <- expectation_items(toy_agreements, desta_core, reps = 2)
  expect_equal(nrow(it), nrow(toy_agreements) * 2 * 2)
  expect_false(anyDuplicated(it$item) > 0)
  expect_false(any(grepl("<text>", it$prompt)))
  expect_true(all(grepl("Respond with JSON only", it$prompt)))
})

test_that("reading items carry the text and the version", {
  ab <- ablate_docs(toy_agreements[1, ], desta_core)
  it <- reading_items(ab, desta_core, "a trade agreement", wordings = "lacks")
  expect_equal(nrow(it), nrow(ab))
  expect_true(all(grepl("<text>", it$prompt, fixed = TRUE)))
  expect_setequal(it$version, ab$version)
})

test_that("item builders reject bad input", {
  expect_error(expectation_items(toy_agreements, desta_core, reps = 0), "whole number")
  expect_error(expectation_items(toy_agreements, desta_core, wordings = "maybe"), "contains")
  expect_error(expectation_items(data.frame(id = 1), desta_core), "description")
  expect_error(expectation_items(rbind(toy_agreements[1, ], toy_agreements[1, ]), desta_core), "unique")
  expect_error(reading_items(toy_agreements, desta_core, doc_type = c("a", "b")), "single string")
})

test_that("estimate_load counts calls and tokens", {
  it <- expectation_items(toy_agreements, desta_core, reps = 1)
  l <- estimate_load(it, models = 2, price_in = 1, price_out = 1)
  expect_equal(l$calls, nrow(it) * 2)
  expect_gt(l$cost, 0)
})
