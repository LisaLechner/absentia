test_that("ask_models writes one line per call and resumes without asking twice", {
  run <- toy_run()
  expect_equal(nrow(absentia:::read_records(run$file)), nrow(run$questions))
  ask_models(run$questions, run$model, run$file, quiet = TRUE)
  expect_equal(nrow(absentia:::read_records(run$file)), nrow(run$questions))
  record <- jsonlite::fromJSON(readLines(run$file, n = 1))
  expected_fields <- c("settings", "system_prompt", "time", "absentia_version", "input_tokens")
  expect_true(all(expected_fields %in% names(record)))
})

test_that("failed calls are recorded, reported and tried again", {
  attempts <- 0
  flaky <- model_function(function(system, prompt) {
    attempts <<- attempts + 1
    if (attempts == 1) stop("server down")
    "{\"x\": {\"answer\": \"no\", \"probability\": 20}}"
  }, label = "flaky")
  q <- questions_without_text(toy_constitutions[1, ], categories("x", "something"),
                              wordings = "contains", repetitions = 1)
  file <- withr::local_tempfile(fileext = ".jsonl")
  expect_warning(ask_models(q, flaky, file, quiet = TRUE), "failed")
  answers <- ask_models(q, flaky, file, quiet = TRUE)
  expect_equal(nrow(answers), 1)
  expect_equal(answers$prob_present, 20)
})

test_that("ask_models guards against common mistakes", {
  q <- questions_without_text(toy_constitutions[1, ], constitution_rights, repetitions = 1)
  file <- withr::local_tempfile(fileext = ".jsonl")
  mock <- model_mock(constitution_rights, common_beliefs())
  expect_error(ask_models(q, list(mock, mock), file), "same label")
  expect_error(ask_models(q, "gemma", file), "model made with")
  nowhere <- file.path(tempdir(), "no-such-folder", "answers.jsonl")
  expect_error(ask_models(q, mock, nowhere), "does not exist")

  long <- questions_with_text(data.frame(id = "a", text = strrep("word ", 5000)),
                              constitution_rights, "a text")
  httr2::local_mocked_responses(fake_reply(list(message = list(content = "{\"x\": {}}"))))
  expect_warning(ask_models(long[1, ], model_ollama("x", num_ctx = 1000), file, quiet = TRUE),
                 "num_ctx")
})

test_that("both wordings are translated into the same claim", {
  answers <- as_answers(data.frame(
    model = "m", doc = 1, condition = "without_text", wording = c("contains", "lacks"),
    category = "x", answer = c("yes", "no"), probability = c(80, 80)
  ))
  expect_equal(answers$claims_present, c(TRUE, TRUE))
  expect_equal(answers$prob_present, c(80, 20))
  expect_error(as_answers(data.frame(model = "m")), "needs columns")
  wrong_condition <- data.frame(model = "m", doc = 1, condition = "x", wording = "lacks",
                                category = "c", answer = "no")
  expect_error(as_answers(wrong_condition), "without_text")
})
