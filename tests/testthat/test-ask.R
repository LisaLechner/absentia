test_that("ask_models writes one line per call and resumes without repeating", {
  r <- toy_run()
  expect_equal(nrow(absentia:::read_raw(r$file)), nrow(r$items))
  ask_models(r$items, r$model, r$file, quiet = TRUE)
  expect_equal(nrow(absentia:::read_raw(r$file)), nrow(r$items))
  rec <- jsonlite::fromJSON(readLines(r$file, n = 1))
  expect_true(all(c("settings", "system", "time", "absentia", "tokens_in") %in% names(rec)))
})

test_that("failed calls are recorded, reported and retried", {
  calls <- 0
  flaky <- model_function(function(system, prompt) {
    calls <<- calls + 1
    if (calls == 1) stop("server down") else "{\"x\": {\"answer\": \"no\", \"probability\": 20}}"
  }, label = "flaky")
  it <- expectation_items(toy_agreements[1, ], provisions("x", "something"), wordings = "contains", reps = 1)
  f <- withr::local_tempfile(fileext = ".jsonl")
  expect_warning(ask_models(it, flaky, f, quiet = TRUE), "failed")
  a <- ask_models(it, flaky, f, quiet = TRUE)
  expect_equal(nrow(a), 1)
  expect_equal(a$p_present, 20)
})

test_that("ask_models guards against common mistakes", {
  it <- expectation_items(toy_agreements[1, ], desta_core, reps = 1)
  f <- withr::local_tempfile(fileext = ".jsonl")
  m <- model_mock(desta_core, mock_priors())
  expect_error(ask_models(it, list(m, m), f), "share the label")
  expect_error(ask_models(it, "gemma", f), "model made with")
  big <- reading_items(data.frame(id = "a", text = strrep("word ", 5000)), desta_core, "a text")
  answer <- list(message = list(content = "{\"x\": {\"answer\": \"no\"}}"))
  httr2::local_mocked_responses(function(req) httr2::response_json(body = answer))
  expect_warning(ask_models(big[1, ], model_ollama("x", num_ctx = 1000), f, quiet = TRUE), "num_ctx")
})

test_that("read_answers and as_answers translate both wordings into claims", {
  a <- as_answers(data.frame(model = "m", doc = 1, condition = "expect", wording = c("contains", "lacks"),
                             provision = "x", answer = c("yes", "no"), probability = c(80, 80)))
  expect_equal(a$says_present, c(TRUE, TRUE))
  expect_equal(a$p_present, c(80, 20))
  expect_error(as_answers(data.frame(model = "m")), "needs the column")
})
