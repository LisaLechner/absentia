#' Choose the models to test
#'
#' You decide which models to test; any mix works in one run. Each function below describes one
#' model: where it runs, under which name and with which settings. [ask_models()] then sends the
#' questions to every model you list. The settings are saved with every answer, so you can report
#' them and repeat the run. API keys are read from the environment and never saved.
#'
#' The models themselves are not part of the package. `vignette("setup")` shows how to install a
#' model on your own computer or get an API key, and [check_models()] whether each model answers.
#'
#' * `model_ollama()`: a model on your own computer, served by [Ollama](https://ollama.com).
#'   Nothing leaves the computer, which makes this the choice for confidential documents.
#' * `model_anthropic()`: Claude, through Anthropic's API (key in `ANTHROPIC_API_KEY`).
#' * `model_openai()`: any service that offers the OpenAI interface: OpenAI itself, Google Gemini
#'   (`https://generativelanguage.googleapis.com/v1beta/openai`), Mistral
#'   (`https://api.mistral.ai/v1`), OpenRouter (`https://openrouter.ai/api/v1`, many models
#'   behind one key), Together, Groq, or a vLLM or LM Studio server.
#' * `model_function()`: anything else, through an R function `f(system, prompt)` that returns
#'   the answer as text, e.g. a wrapper around an 'ellmer' chat or your institute's server.
#' * [model_mock()]: a simulated model with known expectations, for trying the package offline.
#'
#' @param name The model as the provider names it, e.g. `"gemma4:26b"` or `"claude-sonnet-5-5"`.
#' @param label The model's name in tables and figures. Defaults to `name`.
#' @param num_ctx `model_ollama()`: the context window in tokens. Ollama's default is small, and
#'   Ollama **cuts longer prompts without warning**; set it to cover the longest prompt (see
#'   [estimate_cost()]). [ask_models()] warns if it is too small.
#' @param think `model_ollama()`: `FALSE` switches off the thinking phase of reasoning models,
#'   which can otherwise use up `max_tokens` and leave an empty answer; `NULL` sends no setting,
#'   for models without a thinking phase.
#' @param temperature Sampling temperature; `NULL` sends none, for models that refuse one.
#' @param seed Random seed sent with each call, where the provider supports it; `NULL` sends none.
#' @param max_tokens Upper limit on the length of each answer, in tokens.
#' @param base_url Address of the server.
#' @param api_key API key. Read from the environment by default; never write a key into a script.
#' @param timeout Seconds to wait for each answer.
#' @return An object of class `absentia_model`.
#' @seealso [check_models()] to see whether each model answers, [ask_models()] to send the
#'   questions.
#' @examples
#' model_ollama("gemma4:26b", num_ctx = 65536, label = "Gemma 4 26B")
#' \dontrun{
#' models <- list(
#'   model_ollama("gemma4:26b", num_ctx = 65536, label = "Gemma 4 26B"),
#'   model_anthropic("claude-sonnet-5-5", label = "Claude Sonnet 5.5"),
#'   model_openai("gpt-6-luna", temperature = NULL, max_tokens_field = "max_completion_tokens",
#'                label = "GPT-6 Luna"),
#'   model_openai("gemini-3-flash", label = "Gemini 3 Flash",
#'                base_url = "https://generativelanguage.googleapis.com/v1beta/openai",
#'                api_key = Sys.getenv("GEMINI_API_KEY"))
#' )
#' }
#' @name models
NULL

#' @rdname models
#' @export
model_ollama <- function(name, num_ctx = 32768, think = FALSE, temperature = 0, seed = 1,
                         max_tokens = 2000, base_url = "http://localhost:11434", timeout = 3600,
                         label = name) {
  check_string(name, "name")
  settings <- list(
    provider = "ollama", model = name, num_ctx = num_ctx, think = think,
    temperature = temperature, seed = seed, max_tokens = max_tokens, base_url = base_url
  )
  new_model(label, settings, function(system, prompt) {
    options <- c(
      list(num_ctx = num_ctx, num_predict = max_tokens),
      if (!is.null(temperature)) list(temperature = temperature),
      if (!is.null(seed)) list(seed = seed)
    )
    body <- c(
      list(model = name, stream = FALSE, messages = chat_messages(system, prompt),
           options = options),
      if (!is.null(think)) list(think = think)
    )
    url <- paste0(sub("/$", "", base_url), "/api/chat")
    reply <- tryCatch(
      post_json(url, body, timeout = timeout, tries = 3),
      httr2_failure = function(e) {
        cli::cli_abort(c(
          "Ollama does not answer at {.url {base_url}}.",
          i = "Start the Ollama app, or check {.arg base_url}.",
          i = "No Ollama yet? See {.code vignette(\"setup\", package = \"absentia\")}."
        ), call = NULL)
      },
      httr2_http_404 = function(e) {
        installed <- ollama_installed(base_url)
        cli::cli_abort(c(
          "Ollama has no model called {.val {name}}.",
          i = "Download it in the Terminal with {.code ollama pull {name}}.",
          i = if (length(installed)) "Installed models: {.val {installed}}."
        ), call = NULL)
      }
    )
    model_reply(
      text = reply$message$content, finish = reply$done_reason,
      input_tokens = reply$prompt_eval_count, output_tokens = reply$eval_count
    )
  })
}

#' @rdname models
#' @param effort `model_anthropic()`: how much effort the model puts into its answer: `"low"`,
#'   `"medium"` or `"high"`. Low is enough for yes/no coding and keeps costs down.
#' @export
model_anthropic <- function(name = "claude-sonnet-5-5", effort = "low", max_tokens = 4000,
                            api_key = Sys.getenv("ANTHROPIC_API_KEY"), timeout = 1800,
                            label = name) {
  check_string(name, "name")
  settings <- list(
    provider = "anthropic", model = name, effort = effort, max_tokens = max_tokens,
    temperature = "provider default", thinking = "between_tools"
  )
  new_model(label, settings, function(system, prompt) {
    if (!nzchar(api_key)) {
      cli::cli_abort(c(
        "No API key for Anthropic: {.envvar ANTHROPIC_API_KEY} is empty.",
        i = "Create a key at {.url https://platform.claude.com} (Settings, API keys).",
        i = "Save it as {.code ANTHROPIC_API_KEY=sk-ant-...} in {.file .Renviron} and restart R.",
        i = "Step by step: {.code vignette(\"setup\", package = \"absentia\")}."
      ), call = NULL)
    }
    body <- list(
      model = name, max_tokens = max_tokens, system = system,
      thinking = list(type = "between_tools"),   # answer directly, without a long thinking phase
      output_config = list(effort = effort),
      messages = list(list(role = "user", content = prompt))
    )
    reply <- post_json(
      "https://api.anthropic.com/v1/messages", body, timeout = timeout, tries = 4,
      headers = list(`x-api-key` = api_key, `anthropic-version` = "2023-06-01"),
      redact = "x-api-key"
    )
    text_blocks <- Filter(function(block) identical(block$type, "text"), reply$content)
    model_reply(
      text = paste(vapply(text_blocks, function(block) block$text, ""), collapse = ""),
      finish = reply$stop_reason,
      input_tokens = reply$usage$input_tokens, output_tokens = reply$usage$output_tokens
    )
  })
}

#' @rdname models
#' @param max_tokens_field `model_openai()`: the name of the length setting. Newer OpenAI
#'   reasoning models expect `"max_completion_tokens"`.
#' @param extra `model_openai()`: further settings for the request, e.g.
#'   `list(reasoning_effort = "low")`. Saved with every answer.
#' @export
model_openai <- function(name, base_url = "https://api.openai.com/v1",
                         api_key = Sys.getenv("OPENAI_API_KEY"), temperature = 0, seed = 1,
                         max_tokens = 2000, max_tokens_field = "max_tokens", extra = list(),
                         timeout = 1800, label = name) {
  check_string(name, "name")
  settings <- c(
    list(provider = "openai-compatible", model = name, base_url = base_url,
         temperature = temperature, seed = seed, max_tokens = max_tokens),
    extra
  )
  new_model(label, settings, function(system, prompt) {
    body <- c(list(model = name, messages = chat_messages(system, prompt)), extra)
    body[[max_tokens_field]] <- max_tokens
    if (!is.null(temperature)) body$temperature <- temperature
    if (!is.null(seed)) body$seed <- seed
    url <- paste0(sub("/$", "", base_url), "/chat/completions")
    reply <- post_json(url, body, timeout = timeout, tries = 4, bearer = api_key)
    choice <- reply$choices[[1]]
    model_reply(
      text = choice$message$content, finish = choice$finish_reason,
      input_tokens = reply$usage$prompt_tokens, output_tokens = reply$usage$completion_tokens
    )
  })
}

#' @rdname models
#' @param fn `model_function()`: a function `f(system, prompt)` that returns the answer as text.
#' @param settings `model_function()`: a named list describing the model, saved with every
#'   answer.
#' @export
model_function <- function(fn, label, settings = list()) {
  if (!is.function(fn)) {
    cli::cli_abort("{.arg fn} must be a function {.code f(system, prompt)}.")
  }
  check_string(label, "label")
  new_model(label, c(list(provider = "function"), settings), function(system, prompt) {
    model_reply(text = as.character(fn(system, prompt))[1])
  })
}

#' @export
print.absentia_model <- function(x, ...) {
  cat(cli::format_inline("{.cls absentia_model} {.strong {x$label}}"), "\n")
  shown <- x$settings[!vapply(x$settings, is.null, TRUE)]
  values <- vapply(shown, function(v) paste(format(v), collapse = " "), "")
  cat(paste0("  ", names(shown), ": ", values, "\n"), sep = "")
  invisible(x)
}

# ---- Internals -----------------------------------------------------------------------------------

# A model: its label, its settings, and a function(system, prompt) that returns model_reply().
new_model <- function(label, settings, call) {
  check_string(label, "label")
  structure(list(label = label, settings = settings, call = call), class = "absentia_model")
}

model_reply <- function(text = NULL, finish = NULL, input_tokens = NULL, output_tokens = NULL) {
  list(
    text = text %||% "", finish = finish %||% NA_character_,
    input_tokens = input_tokens %||% NA_integer_, output_tokens = output_tokens %||% NA_integer_
  )
}

chat_messages <- function(system, prompt) {
  list(list(role = "system", content = system), list(role = "user", content = prompt))
}

post_json <- function(url, body, timeout, tries, headers = list(), redact = character(),
                      bearer = "") {
  request <- httr2::request(url) |>
    httr2::req_user_agent("absentia (https://github.com/LisaLechner/absentia)") |>
    httr2::req_body_json(body, auto_unbox = TRUE) |>
    httr2::req_timeout(timeout) |>
    httr2::req_retry(max_tries = tries) |>
    httr2::req_error(body = error_message)
  if (length(headers)) {
    request <- httr2::req_headers(request, !!!headers, .redact = redact)
  }
  if (nzchar(bearer)) {
    request <- httr2::req_auth_bearer_token(request, bearer)
  }
  httr2::resp_body_json(httr2::req_perform(request))
}

# The names of the models Ollama has downloaded, or nothing if it cannot be asked.
ollama_installed <- function(base_url) {
  tags <- tryCatch(
    httr2::request(paste0(sub("/$", "", base_url), "/api/tags")) |>
      httr2::req_timeout(10) |>
      httr2::req_perform() |>
      httr2::resp_body_json(),
    error = function(e) NULL
  )
  vapply(tags$models %||% list(), function(model) model$name %||% "", "")
}

# The provider's own explanation of a failed request ("invalid x-api-key", "model not found"),
# added to the error message.
error_message <- function(response) {
  body <- tryCatch(httr2::resp_body_json(response), error = function(e) NULL)
  error <- body$error
  message <- if (is.list(error)) error$message else error
  if (is.character(message) && length(message)) message[1] else NULL
}
