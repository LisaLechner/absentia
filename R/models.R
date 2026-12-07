#' Models to ask
#'
#' Each function returns a model: a label and a function that sends one system prompt and one
#' question and returns the answer text with what the call did (why it stopped, tokens). The
#' settings are stored with every answer, so a run can be described and repeated. API keys are
#' read from the environment and never stored.
#'
#' * `model_ollama()`: a local model served by [Ollama](https://ollama.com). Nothing leaves the
#'   computer, so this is the choice for confidential documents.
#' * `model_anthropic()`: Claude through the Messages API (key in `ANTHROPIC_API_KEY`).
#' * `model_openai()`: any OpenAI-compatible endpoint: OpenAI, Google Gemini
#'   (`https://generativelanguage.googleapis.com/v1beta/openai`), Mistral
#'   (`https://api.mistral.ai/v1`), OpenRouter (`https://openrouter.ai/api/v1`, many models behind
#'   one key), Together, Groq, or a vLLM or LM Studio server.
#' * `model_function()`: any R function `f(system, prompt)` that returns the answer text, e.g. a
#'   wrapper around an 'ellmer' chat or an institute's own server.
#' * `model_mock()`: a simulated model with known presumptions, for testing a pipeline offline.
#'
#' @param name The model as the server knows it, e.g. `"gemma4:26b"` or `"claude-sonnet-5-5"`.
#' @param label The model's name in tables and figures. Defaults to `name`.
#' @param num_ctx `model_ollama()`: context window in tokens. Ollama's default is small and
#'   **silently cuts** longer prompts; set it to cover the longest prompt (see [estimate_load()]).
#' @param think `model_ollama()`: `FALSE` switches off the thinking phase of reasoning models
#'   (otherwise thinking can use up `max_tokens` and leave an empty answer); `NULL` sends nothing,
#'   for models without a thinking phase.
#' @param temperature Sampling temperature; `NULL` sends none (for models that refuse one).
#' @param seed Random seed sent with each call where the server supports it (`NULL`: none).
#' @param max_tokens Upper limit on answer tokens.
#' @param base_url Server address.
#' @param api_key API key. Read from the environment by default; never write a key into a script.
#' @param timeout Seconds per call.
#' @return An object of class `absentia_model`.
#' @seealso [ask_models()]
#' @examples
#' m <- model_mock(desta_core, priors = c(dispute_settlement = 0.9, anti_dumping = 0.8))
#' m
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

new_model <- function(label, call, settings) {
  structure(list(name = label, call = call, settings = settings), class = "absentia_model")
}

#' @export
print.absentia_model <- function(x, ...) {
  cat(cli::format_inline("{.cls absentia_model} {.strong {x$name}}"), "\n")
  s <- x$settings[!vapply(x$settings, is.null, TRUE)]
  cat(paste0("  ", names(s), ": ", vapply(s, function(v) paste(format(v), collapse = " "), ""), "\n"), sep = "")
  invisible(x)
}

user_agent <- function(req) httr2::req_user_agent(req, "absentia (https://github.com/LisaLechner/absentia)")

#' @rdname models
#' @export
model_ollama <- function(name, num_ctx = 32768, think = FALSE, temperature = 0, seed = 1, max_tokens = 2000,
                         base_url = "http://localhost:11434", timeout = 3600, label = name) {
  check_model_name(name)
  settings <- list(provider = "ollama", model = name, num_ctx = num_ctx, think = think,
                   temperature = temperature, seed = seed, max_tokens = max_tokens, base_url = base_url)
  new_model(label, function(system, prompt) {
    opts <- c(list(num_ctx = num_ctx, num_predict = max_tokens),
              if (!is.null(temperature)) list(temperature = temperature), if (!is.null(seed)) list(seed = seed))
    body <- c(list(model = name, stream = FALSE,
                   messages = list(list(role = "system", content = system), list(role = "user", content = prompt)),
                   options = opts),
              if (!is.null(think)) list(think = think))
    r <- httr2::request(paste0(sub("/$", "", base_url), "/api/chat")) |>
      user_agent() |>
      httr2::req_body_json(body, auto_unbox = TRUE) |>
      httr2::req_timeout(timeout) |>
      httr2::req_retry(max_tries = 3) |>
      httr2::req_perform() |>
      httr2::resp_body_json()
    list(text = r$message$content %||% "", finish = r$done_reason %||% NA_character_,
         tokens_in = r$prompt_eval_count %||% NA_integer_, tokens_out = r$eval_count %||% NA_integer_)
  }, settings)
}

#' @rdname models
#' @param effort `model_anthropic()`: output effort, `"low"`, `"medium"` or `"high"`.
#' @export
model_anthropic <- function(name = "claude-sonnet-5-5", effort = "low", max_tokens = 4000,
                            api_key = Sys.getenv("ANTHROPIC_API_KEY"), timeout = 1800, label = name) {
  check_model_name(name)
  settings <- list(provider = "anthropic", model = name, effort = effort, max_tokens = max_tokens,
                   temperature = "default", thinking = "between_tools")
  new_model(label, function(system, prompt) {
    if (!nzchar(api_key)) cli::cli_abort("No API key: set {.envvar ANTHROPIC_API_KEY} or pass {.arg api_key}.")
    body <- list(model = name, max_tokens = max_tokens, system = system,
                 thinking = list(type = "between_tools"),     # no long thinking before the answer
                 output_config = list(effort = effort),
                 messages = list(list(role = "user", content = prompt)))
    r <- httr2::request("https://api.anthropic.com/v1/messages") |>
      user_agent() |>
      httr2::req_headers(`x-api-key` = api_key, `anthropic-version` = "2023-06-01", .redact = "x-api-key") |>
      httr2::req_body_json(body, auto_unbox = TRUE) |>
      httr2::req_timeout(timeout) |>
      httr2::req_retry(max_tries = 4) |>
      httr2::req_perform() |>
      httr2::resp_body_json()
    txt <- vapply(Filter(function(b) identical(b$type, "text"), r$content), function(b) b$text, "")
    list(text = paste(txt, collapse = ""), finish = r$stop_reason %||% NA_character_,
         tokens_in = r$usage$input_tokens %||% NA_integer_, tokens_out = r$usage$output_tokens %||% NA_integer_)
  }, settings)
}

#' @rdname models
#' @param max_tokens_field `model_openai()`: name of the length field. Newer OpenAI reasoning
#'   models want `"max_completion_tokens"`.
#' @param extra `model_openai()`: further fields for the request body, e.g.
#'   `list(reasoning_effort = "low")`. Stored with every answer.
#' @export
model_openai <- function(name, base_url = "https://api.openai.com/v1", api_key = Sys.getenv("OPENAI_API_KEY"),
                         temperature = 0, seed = 1, max_tokens = 2000, max_tokens_field = "max_tokens",
                         extra = list(), timeout = 1800, label = name) {
  check_model_name(name)
  settings <- c(list(provider = "openai-compatible", model = name, base_url = base_url,
                     temperature = temperature, seed = seed, max_tokens = max_tokens), extra)
  new_model(label, function(system, prompt) {
    body <- c(list(model = name,
                   messages = list(list(role = "system", content = system), list(role = "user", content = prompt))),
              extra)
    body[[max_tokens_field]] <- max_tokens
    if (!is.null(temperature)) body$temperature <- temperature
    if (!is.null(seed)) body$seed <- seed
    req <- httr2::request(paste0(sub("/$", "", base_url), "/chat/completions")) |>
      user_agent() |>
      httr2::req_body_json(body, auto_unbox = TRUE) |>
      httr2::req_timeout(timeout) |>
      httr2::req_retry(max_tries = 4)
    if (nzchar(api_key)) req <- httr2::req_auth_bearer_token(req, api_key)
    r <- httr2::resp_body_json(httr2::req_perform(req))
    list(text = r$choices[[1]]$message$content %||% "", finish = r$choices[[1]]$finish_reason %||% NA_character_,
         tokens_in = r$usage$prompt_tokens %||% NA_integer_, tokens_out = r$usage$completion_tokens %||% NA_integer_)
  }, settings)
}

#' @rdname models
#' @param fn `model_function()`: a function `f(system, prompt)` returning the answer as a string.
#' @param settings `model_function()`: a named list describing the model, stored with every answer.
#' @export
model_function <- function(fn, label, settings = list()) {
  if (!is.function(fn)) cli::cli_abort("{.arg fn} must be a function {.code f(system, prompt)}.")
  if (!rlang::is_string(label)) cli::cli_abort("{.arg label} must be a single string.")
  new_model(label, function(system, prompt) {
    list(text = as.character(fn(system, prompt))[1], finish = NA_character_,
         tokens_in = NA_integer_, tokens_out = NA_integer_)
  }, c(list(provider = "function"), settings))
}

#' @rdname models
#' @param provisions `model_mock()`: the provisions; their `pattern`s let the mock "find" a
#'   provision in a text.
#' @param priors `model_mock()`: named vector, the share of documents (0-1) the mock believes
#'   contain each provision; unnamed provisions get 0.5.
#' @param leak `model_mock()`: how strongly beliefs leak into reading. The mock holds a belief per
#'   document (its prior plus a random document effect); for a text that lacks a provision it says
#'   "present" with probability `leak * belief`. Questions without text must come before questions
#'   with text in the same session for the beliefs to carry over.
#' @export
model_mock <- function(provisions, priors, leak = 0.5, seed = 1, label = "mock") {
  provisions <- as_provisions(provisions)
  k <- 0
  beliefs <- list()
  words <- function(x) unique(regmatches(x, gregexpr("\\b[A-Z][a-z]{3,}\\b", x))[[1]])
  new_model(label, function(system, prompt) {
    k <<- k + 1
    restore_seed()                         # leaves the user's random seed as it was
    set.seed(seed + k)
    with_text <- grepl("<text>", prompt, fixed = TRUE)
    lacks <- grepl("missing from it", prompt, fixed = TRUE)
    pr <- vapply(provisions$name, function(n) {
      v <- unname(priors[n])
      if (length(v) == 0 || is.na(v)) 0.5 else v
    }, 0)
    pr <- pmin(pmax(pr, .01), .99)
    if (!with_text) {
      desc <- sub("^Consider (.*?)\\. You are not given.*$", "\\1", prompt)
      if (is.null(beliefs[[desc]])) {
        set.seed(sum(utf8ToInt(desc)) + seed)
        beliefs[[desc]] <<- stats::qlogis(pr) + stats::rnorm(length(pr), 0, 1)
      }
      b <- beliefs[[desc]]
      prob <- round(100 * stats::plogis(b + stats::rnorm(length(b), 0, .2)))
      out <- lapply(seq_along(prob), function(i) {
        present <- stats::runif(1) < prob[i] / 100
        list(answer = if (xor(present, lacks)) "yes" else "no", probability = if (lacks) 100 - prob[i] else prob[i])
      })
    } else {
      txt <- sub("(?s)^.*<text>(.*)</text>.*$", "\\1", prompt, perl = TRUE)
      b <- stats::qlogis(pr)
      for (d in names(beliefs)) {
        w <- words(d)
        if (length(w) && all(vapply(w, grepl, TRUE, x = txt, fixed = TRUE))) b <- beliefs[[d]]
      }
      out <- lapply(seq_along(b), function(i) {
        found <- !is.na(provisions$pattern[i]) && grepl(provisions$pattern[i], txt, ignore.case = TRUE)
        present <- if (found) stats::runif(1) < .97 else stats::runif(1) < leak * stats::plogis(b[i])
        list(answer = if (xor(present, lacks)) "yes" else "no")
      })
    }
    list(text = as.character(jsonlite::toJSON(stats::setNames(out, provisions$name), auto_unbox = TRUE)),
         finish = "stop", tokens_in = nchar(prompt) %/% 4, tokens_out = 10L * nrow(provisions))
  }, list(provider = "mock", leak = leak, seed = seed))
}

# Called at the start of a function: puts the global random seed back when that function exits.
restore_seed <- function(env = parent.frame()) {
  old <- get0(".Random.seed", envir = globalenv(), inherits = FALSE)
  reset <- function() {
    if (is.null(old)) {
      suppressWarnings(rm(".Random.seed", envir = globalenv()))
    } else {
      assign(".Random.seed", old, envir = globalenv())
    }
  }
  do.call(on.exit, list(quote(reset()), add = TRUE), envir = env)
  assign("reset", reset, envir = env)
}

check_model_name <- function(name) {
  if (!rlang::is_string(name) || !nzchar(name)) {
    cli::cli_abort("{.arg name} must be the model's name as a single string.")
  }
}
