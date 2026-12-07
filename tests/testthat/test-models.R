ok_json <- function(body) function(req) httr2::response_json(body = body)

test_that("model_ollama sends the settings and reads the answer", {
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- req
    httr2::response_json(body = list(message = list(content = "{\"x\": {\"answer\": \"yes\"}}"),
                                     done_reason = "stop", prompt_eval_count = 10, eval_count = 5))
  })
  m <- model_ollama("gemma4:26b", num_ctx = 1000, label = "Gemma")
  r <- m$call("sys", "question")
  expect_equal(r$finish, "stop")
  expect_equal(r$tokens_in, 10)
  b <- seen$body$data
  expect_equal(b$options$num_ctx, 1000)
  expect_false(b$think)
  expect_equal(b$messages[[1]]$content, "sys")
  expect_equal(m$name, "Gemma")
})

test_that("model_anthropic sends no temperature and keeps only text blocks", {
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- req
    httr2::response_json(body = list(content = list(list(type = "thinking", thinking = "hm"),
                                                    list(type = "text", text = "{}")),
                                     stop_reason = "end_turn", usage = list(input_tokens = 3, output_tokens = 2)))
  })
  m <- model_anthropic(api_key = "test-key")
  r <- m$call("sys", "question")
  expect_equal(r$text, "{}")
  expect_null(seen$body$data$temperature)
  expect_equal(seen$body$data$system, "sys")
  expect_false(any(grepl("test-key", unlist(m$settings))))     # keys are never stored
})

test_that("model_openai honours max_tokens_field, extra and temperature = NULL", {
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- req
    httr2::response_json(body = list(choices = list(list(message = list(content = "{}"), finish_reason = "stop")),
                                     usage = list(prompt_tokens = 1, completion_tokens = 1)))
  })
  m <- model_openai("x", api_key = "k", temperature = NULL, max_tokens_field = "max_completion_tokens",
                    extra = list(reasoning_effort = "none"))
  m$call("sys", "q")
  b <- seen$body$data
  expect_equal(b$max_completion_tokens, 2000)
  expect_null(b$max_tokens)
  expect_null(b$temperature)
  expect_equal(b$reasoning_effort, "none")
})

test_that("model_function wraps any function; the mock leaves the user's seed alone", {
  m <- model_function(function(system, prompt) "{}", label = "f")
  expect_equal(m$call("s", "p")$text, "{}")
  set.seed(42)
  a <- stats::runif(1)
  set.seed(42)
  model_mock(desta_core, mock_priors())$call("s", "Consider X. You are not given it")
  b <- stats::runif(1)
  expect_equal(a, b)
  expect_output(print(m), "absentia_model")
})
