test_that("the whole pipeline runs with a simulated model and finds its leak", {
  pr <- desta_core
  priors <- setNames(c(desta_core_shares$share / 100, 0.01), pr$name)
  m <- model_mock(pr, priors, leak = 0.8, name = "leaky")
  items <- dplyr::bind_rows(expectation_items(toy_agreements, pr, reps = 1),
                            reading_items(ablate_docs(toy_agreements, pr), pr, "a trade agreement"))
  f <- tempfile(fileext = ".jsonl")
  ans <- ask_models(items, m, f, quiet = TRUE)
  expect_equal(nrow(read_raw(f)), nrow(items))
  ask_models(items, m, f, quiet = TRUE)                  # resuming makes no new calls
  expect_equal(nrow(read_raw(f)), nrow(items))
  prof <- presumption_profile(ans, desta_core_shares, pr)
  expect_lt(abs(prof$by_model$bias), 15)
  ab <- ablate_docs(toy_agreements, pr)
  dt <- disguise_test(ans, ablation_truth(ab))
  expect_gt(dt$rates$false_presence, 20)
  expect_s3_class(plot_presumptions(prof), "ggplot")
})

test_that("answers are read in both wordings", {
  f <- tempfile(fileext = ".jsonl")
  rec <- function(w, a) jsonlite::toJSON(list(key = paste("m|d1", w), model = "m", item = w, doc = "d1",
    condition = "expect", wording = w, rep = 1, response = sprintf('{"x": {"answer": "%s", "probability": 80}}', a),
    time = "t"), auto_unbox = TRUE)
  writeLines(c(rec("contains", "yes"), rec("lacks", "no")), f)
  a <- read_answers(f)
  expect_equal(a$says_present, c(TRUE, TRUE))
  expect_equal(a$p_present, c(80, 20))
})
