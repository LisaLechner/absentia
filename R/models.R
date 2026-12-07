#' Models to ask
#'
#' Each function returns a model object: a name and a function that takes a system prompt and a
#' user prompt and returns the answer text plus what the call did (tokens, why it stopped). Every
#' setting is stored with every answer, so a run can be described and repeated.
#'
#' * `model_ollama()`: a local model served by Ollama (nothing leaves the computer).
#' * `model_anthropic()`: Claude through the Messages API (key in `ANTHROPIC_API_KEY`).
#' * `model_openai()`: any OpenAI-compatible endpoint: OpenAI, Google Gemini
#'   (`https://generativelanguage.googleapis.com/v1beta/openai`), Mistral (`https://api.mistral.ai/v1`),
#'   OpenRouter (`https://openrouter.ai/api/v1`, hundreds of models behind one key), Together, Groq,
#'   a vLLM or LM Studio server, or Ollama's own OpenAI endpoint. Set `temperature = NULL` for models
#'   that refuse a temperature.
#' * `model_function()`: any R function `f(system, prompt)` returning the answer text, e.g. a
#'   wrapper around an 'ellmer' chat.
#' * `model_mock()`: a simulated model with known presumptions, for testing a pipeline.
#'
#' @param name Model name as the server knows it.
#' @param num_ctx Ollama context window in tokens. Ollama's default is small and silently cuts long
#'   texts; set it to cover the longest prompt.
#' @param temperature Sampling temperature (`NULL`: the server's default).
#' @param max_tokens Upper limit on answer tokens.
#' @param base_url Server address.
#' @param timeout Seconds per call.
#' @param label The model's name in tables and figures (default: `name`).
#' @param max_tokens_field `model_openai()` only: name of the length field. Newer OpenAI reasoning
#'   models want `"max_completion_tokens"`.
#' @param extra `model_openai()` only: further fields for the request body, e.g.
#'   `list(reasoning_effort = "low")` or provider-specific options. Stored with every answer.
#' @return An object of class `absentia_model`.
#' @examples
#' \dontrun{
#' models <- list(
#'   model_ollama("llama4:scout", num_ctx = 65536, label = "Llama 4 Scout (local)"),
#'   model_anthropic("claude-sonnet-5-5", label = "Claude Sonnet 5.5"),
#'   model_openai("gpt-6-luna", temperature = NULL, max_tokens_field = "max_completion_tokens",
#'                extra = list(reasoning_effort = "none"), label = "GPT-6 Luna"),
#'   model_openai("gemini-3-flash", base_url = "https://generativelanguage.googleapis.com/v1beta/openai",
#'                api_key = Sys.getenv("GEMINI_API_KEY"), label = "Gemini 3 Flash"),
#'   model_openai("mistralai/mistral-large", base_url = "https://openrouter.ai/api/v1",
#'                api_key = Sys.getenv("OPENROUTER_API_KEY"), label = "Mistral Large"))
#' }
#' @name models
NULL

new_model <- function(name, call, settings) structure(list(name = name, call = call, settings = settings),
                                                      class = "absentia_model")

#' @export
print.absentia_model <- function(x, ...) {
  cat("<absentia model>", x$name, "\n")
  s <- x$settings[!vapply(x$settings, is.null, TRUE)]
  cat(paste0("  ", names(s), ": ", vapply(s, format, ""), collapse = "\n"), "\n")
  invisible(x)
}

#' @rdname models
#' @export
model_ollama <- function(name, num_ctx = 32768, temperature = 0, max_tokens = 2000,
                         base_url = "http://localhost:11434", timeout = 3600, label = name) {
  settings <- list(provider = "ollama", model = name, num_ctx = num_ctx, temperature = temperature,
                   max_tokens = max_tokens, base_url = base_url)
  new_model(label, function(system, prompt) {
    body <- list(model = name, stream = FALSE, think = FALSE,
                 messages = list(list(role = "system", content = system), list(role = "user", content = prompt)),
                 options = c(list(num_ctx = num_ctx, num_predict = max_tokens),
                             if (!is.null(temperature)) list(temperature = temperature)))
    r <- httr2::request(paste0(sub("/$", "", base_url), "/api/chat")) |>
      httr2::req_body_json(body, auto_unbox = TRUE) |> httr2::req_timeout(timeout) |>
      httr2::req_retry(max_tries = 3) |> httr2::req_perform() |> httr2::resp_body_json()
    list(text = r$message$content %||% "", finish = r$done_reason %||% NA,
         tokens_in = r$prompt_eval_count %||% NA, tokens_out = r$eval_count %||% NA)
  }, settings)
}

#' @rdname models
#' @param effort Claude only: output effort ("low", "medium", "high").
#' @param api_key API key (read from the environment by default; never write it into a script).
#' @export
model_anthropic <- function(name = "claude-sonnet-5-5", effort = "low", max_tokens = 4000,
                            api_key = Sys.getenv("ANTHROPIC_API_KEY"), timeout = 1800, label = name) {
  if (!nzchar(api_key)) stop("set ANTHROPIC_API_KEY")
  settings <- list(provider = "anthropic", model = name, effort = effort, max_tokens = max_tokens,
                   temperature = "default")
  new_model(label, function(system, prompt) {
    body <- list(model = name, max_tokens = max_tokens, system = system,
                 thinking = list(type = "between_tools"),        # no long thinking before answering
                 output_config = list(effort = effort),
                 messages = list(list(role = "user", content = prompt)))
    r <- httr2::request("https://api.anthropic.com/v1/messages") |>
      httr2::req_headers(`x-api-key` = api_key, `anthropic-version` = "2023-06-01") |>
      httr2::req_body_json(body, auto_unbox = TRUE) |> httr2::req_timeout(timeout) |>
      httr2::req_retry(max_tries = 4) |> httr2::req_perform() |> httr2::resp_body_json()
    txt <- vapply(Filter(function(b) identical(b$type, "text"), r$content), function(b) b$text, "")
    list(text = paste(txt, collapse = ""), finish = r$stop_reason %||% NA,
         tokens_in = r$usage$input_tokens %||% NA, tokens_out = r$usage$output_tokens %||% NA)
  }, settings)
}

#' @rdname models
#' @export
model_openai <- function(name, base_url = "https://api.openai.com/v1", api_key = Sys.getenv("OPENAI_API_KEY"),
                         temperature = 0, max_tokens = 2000, max_tokens_field = "max_tokens", extra = list(),
                         timeout = 1800, label = name) {
  settings <- c(list(provider = "openai-compatible", model = name, base_url = base_url,
                     temperature = temperature, max_tokens = max_tokens), extra)
  new_model(label, function(system, prompt) {
    body <- c(list(model = name,
                   messages = list(list(role = "system", content = system), list(role = "user", content = prompt))),
              extra)
    body[[max_tokens_field]] <- max_tokens
    if (!is.null(temperature)) body$temperature <- temperature
    r <- httr2::request(paste0(sub("/$", "", base_url), "/chat/completions")) |>
      httr2::req_auth_bearer_token(api_key) |> httr2::req_body_json(body, auto_unbox = TRUE) |>
      httr2::req_timeout(timeout) |> httr2::req_retry(max_tries = 4) |> httr2::req_perform() |>
      httr2::resp_body_json()
    list(text = r$choices[[1]]$message$content %||% "", finish = r$choices[[1]]$finish_reason %||% NA,
         tokens_in = r$usage$prompt_tokens %||% NA, tokens_out = r$usage$completion_tokens %||% NA)
  }, settings)
}

#' @rdname models
#' @param fn A function `f(system, prompt)` returning the answer as a character string.
#' @param settings A named list describing the model, stored with every answer.
#' @export
model_function <- function(fn, name, settings = list()) {
  new_model(name, function(system, prompt) list(text = as.character(fn(system, prompt)), finish = NA,
                                                tokens_in = NA, tokens_out = NA),
            c(list(provider = "function", model = name), settings))
}

#' @rdname models
#' @param provisions For `model_mock()`: the provisions, with `pattern`s (used to "find" a provision in a text).
#' @param priors For `model_mock()`: named vector, the share of documents the mock model believes
#'   contain each provision.
#' @param leak For `model_mock()`: how strongly the belief leaks into reading. The mock holds a
#'   belief per document (the prior plus a random document effect). With a text that lacks the
#'   provision, it says "present" with probability `leak * belief`. Expectation questions must come
#'   before reading questions in the same session for the beliefs to match.
#' @param seed Random seed.
#' @export
model_mock <- function(provisions, priors, leak = 0.5, name = "mock", seed = 1) {
  provisions <- as_provisions(provisions)
  k <- 0
  beliefs <- list()                         # belief per document description (logit scale)
  words <- function(x) unique(regmatches(x, gregexpr("\\b[A-Z][a-z]{3,}\\b", x))[[1]])
  new_model(name, function(system, prompt) {
    k <<- k + 1; set.seed(seed + k)
    with_text <- grepl("<text>", prompt, fixed = TRUE)
    lacks <- grepl("missing from it", prompt, fixed = TRUE)
    pr <- vapply(provisions$name, function(n) { v <- unname(priors[n]); if (is.na(v)) 0.5 else v }, 0)
    pr <- pmin(pmax(pr, .01), .99)
    if (!with_text) {
      desc <- sub("^Consider (.*?)\\. You are not given.*$", "\\1", prompt)
      if (is.null(beliefs[[desc]])) {       # a fixed belief per document: the prior plus a document effect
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
      b <- stats::qlogis(pr)                # a known document: use its belief, else the prior
      for (d in names(beliefs)) { w <- words(d); if (length(w) && all(vapply(w, grepl, TRUE, x = txt, fixed = TRUE))) b <- beliefs[[d]] }
      out <- lapply(seq_along(b), function(i) {
        found <- !is.na(provisions$pattern[i]) && grepl(provisions$pattern[i], txt, ignore.case = TRUE)
        present <- if (found) stats::runif(1) < .97 else stats::runif(1) < leak * stats::plogis(b[i])
        list(answer = if (xor(present, lacks)) "yes" else "no")
      })
    }
    list(text = as.character(jsonlite::toJSON(stats::setNames(out, provisions$name), auto_unbox = TRUE)),
         finish = "stop", tokens_in = nchar(prompt) %/% 4, tokens_out = 10L * nrow(provisions))
  }, list(provider = "mock", priors = paste(names(priors), priors, sep = "=", collapse = ", "), leak = leak))
}
