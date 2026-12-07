test_that("model_ollama sends its settings and reads the reply", {
  sent <- NULL
  httr2::local_mocked_responses(function(req) {
    sent <<- req
    fake_reply(list(message = list(content = "{\"x\": {\"answer\": \"yes\"}}"),
                    done_reason = "stop", prompt_eval_count = 10, eval_count = 5))(req)
  })
  model <- model_ollama("gemma4:26b", num_ctx = 1000, label = "Gemma")
  reply <- model$call("system text", "question")
  expect_equal(reply$finish, "stop")
  expect_equal(reply$input_tokens, 10)
  expect_equal(sent$body$data$options$num_ctx, 1000)
  expect_false(sent$body$data$think)
  expect_equal(sent$body$data$messages[[1]]$content, "system text")
  expect_equal(model$label, "Gemma")
})

test_that("model_anthropic sends no temperature, keeps only text and never stores the key", {
  sent <- NULL
  httr2::local_mocked_responses(function(req) {
    sent <<- req
    content <- list(list(type = "thinking", thinking = "hm"), list(type = "text", text = "{}"))
    fake_reply(list(content = content, stop_reason = "end_turn",
                    usage = list(input_tokens = 3, output_tokens = 2)))(req)
  })
  model <- model_anthropic(api_key = "secret-test-key")
  reply <- model$call("system text", "question")
  expect_equal(reply$text, "{}")
  expect_null(sent$body$data$temperature)
  expect_equal(sent$body$data$system, "system text")
  expect_false(any(grepl("secret-test-key", unlist(model$settings))))
  expect_error(model_anthropic(api_key = "")$call("s", "q"), "No API key")
})

test_that("model_openai honours max_tokens_field, extra settings and temperature = NULL", {
  sent <- NULL
  httr2::local_mocked_responses(function(req) {
    sent <<- req
    choices <- list(list(message = list(content = "{}"), finish_reason = "stop"))
    fake_reply(list(choices = choices, usage = list(prompt_tokens = 1, completion_tokens = 1)))(req)
  })
  model <- model_openai("x", api_key = "k", temperature = NULL,
                        max_tokens_field = "max_completion_tokens",
                        extra = list(reasoning_effort = "none"))
  model$call("system text", "question")
  expect_equal(sent$body$data$max_completion_tokens, 2000)
  expect_null(sent$body$data$max_tokens)
  expect_null(sent$body$data$temperature)
  expect_equal(sent$body$data$reasoning_effort, "none")
})

test_that("model_function wraps any function", {
  model <- model_function(function(system, prompt) "{}", label = "mine")
  expect_equal(model$call("s", "p")$text, "{}")
  expect_output(print(model), "mine")
  expect_error(model_function("not a function", "x"), "must be a function")
})

test_that("the simulated model checks its input and leaves the session's random seed alone", {
  expect_error(model_mock(constitution_rights, c(0.5)), "named vector")
  expect_error(model_mock(constitution_rights, common_beliefs(), leak = 2), "between 0 and 1")
  set.seed(42)
  first <- stats::runif(1)
  set.seed(42)
  model_mock(constitution_rights, common_beliefs())$call("s", "Consider X. You are not given it")
  expect_equal(stats::runif(1), first)
})

test_that("failed requests explain themselves", {
  sonnet <- model_anthropic(api_key = "wrong")
  httr2::local_mocked_responses(function(req) {
    httr2::response_json(status_code = 401, body = list(
      type = "error", error = list(type = "authentication_error", message = "invalid x-api-key")
    ))
  })
  expect_error(sonnet$call("system", "prompt"), "invalid x-api-key")

  gemma <- model_ollama("gemma4:26b")
  httr2::local_mocked_responses(function(req) {
    if (grepl("api/tags", req$url)) {
      return(httr2::response_json(body = list(models = list(list(name = "qwen3.8:27b")))))
    }
    httr2::response_json(status_code = 404, body = list(error = "model 'gemma4:26b' not found"))
  })
  expect_error(gemma$call("system", "prompt"), "ollama pull gemma4:26b")
  expect_error(gemma$call("system", "prompt"), "qwen3.8:27b")

  httr2::local_mocked_responses(function(req) {
    rlang::abort("Couldn't connect to server", class = "httr2_failure")
  })
  expect_error(gemma$call("system", "prompt"), "Ollama does not answer")
})

test_that("check_models reports, per model, whether it answers and why not", {
  mock <- model_mock(constitution_rights, c(free_expression = 0.9), label = "Mock")
  silent <- model_function(function(system, prompt) "", label = "Silent")
  no_key <- model_anthropic(api_key = "", label = "Sonnet")
  expect_message(check_models(mock), "Mock answers")
  checks <- suppressMessages(check_models(list(mock, silent, no_key)))
  expect_equal(checks$model, c("Mock", "Silent", "Sonnet"))
  expect_equal(checks$answers, c(TRUE, FALSE, FALSE))
  expect_true(is.na(checks$problem[1]))
  expect_match(checks$problem[2], "empty")
  expect_match(checks$problem[3], "No API key")
})
