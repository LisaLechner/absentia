#' A simulated model with known expectations
#'
#' Use `model_mock()` to try the package, or to test your own pipeline, without a model server or
#' an API key. You set what the simulated model believes, and how strongly those beliefs leak into
#' its reading, and can then check that the measures find exactly that.
#'
#' The simulated model holds a belief for every document and category: your `beliefs` value plus
#' a small random amount for each document. Asked without the text, it reports that belief. Asked
#' with the text, it finds a category when the category's `heading` pattern occurs in the text;
#' when it does not, it still says the category is present with probability `leak` times its
#' belief.
#'
#' @param categories Output of [categories()]; the `heading` patterns let the mock "find" a
#'   category in a text.
#' @param beliefs A named vector: for each category, the share of documents (0 to 1) the mock
#'   believes contain it. Categories not named get 0.5.
#' @param leak How strongly beliefs leak into reading, from 0 (reads perfectly) to 1.
#' @param seed Random seed. The mock leaves the random seed of your session unchanged.
#' @param label The model's name in tables and figures.
#' @return An object of class `absentia_model`.
#' @section Note: Ask the questions without text before the questions with text, in the same
#'   session, so that the mock remembers its beliefs about each document.
#' @examples
#' model_mock(constitution_rights, beliefs = c(free_expression = 0.95, free_press = 0.7))
#' @export
model_mock <- function(categories, beliefs, leak = 0.5, seed = 1, label = "mock") {
  categories <- as_categories(categories)
  beliefs_ok <- is.numeric(beliefs) && !is.null(names(beliefs)) &&
    all(beliefs >= 0 & beliefs <= 1, na.rm = TRUE)
  if (!beliefs_ok) {
    cli::cli_abort("{.arg beliefs} must be a named vector of shares between 0 and 1.")
  }
  if (!is.numeric(leak) || length(leak) != 1 || leak < 0 || leak > 1) {
    cli::cli_abort("{.arg leak} must be between 0 and 1.")
  }
  share <- vapply(categories$name, function(n) if (n %in% names(beliefs)) beliefs[[n]] else 0.5, 0)
  base <- stats::qlogis(pmin(pmax(share, 0.01), 0.99))
  memory <- new.env(parent = emptyenv())   # belief per document description, on the logit scale
  calls <- 0

  new_model(label, list(provider = "mock", leak = leak, seed = seed), function(system, prompt) {
    calls <<- calls + 1
    keep_user_seed()
    set.seed(seed + calls)
    claims <- if (grepl("<text>", prompt, fixed = TRUE)) {
      mock_read(prompt, categories, memory, base, leak)
    } else {
      mock_expect(prompt, memory, base, seed)
    }
    answers <- lapply(claims, mock_answer, lacks = grepl("missing from it", prompt, fixed = TRUE))
    json <- jsonlite::toJSON(stats::setNames(answers, categories$name), auto_unbox = TRUE)
    model_reply(
      text = as.character(json), finish = "stop",
      input_tokens = nchar(prompt) %/% 4, output_tokens = 10L * nrow(categories)
    )
  })
}

# A claim (present or not, with an optional probability), phrased for the question's wording.
mock_answer <- function(claim, lacks) {
  answer <- list(answer = if (xor(claim$present, lacks)) "yes" else "no")
  if (!is.null(claim$probability)) {
    answer$probability <- if (lacks) 100 - claim$probability else claim$probability
  }
  answer
}

# Without text: a fixed belief per document (the base belief plus a document effect), reported
# with a little noise.
mock_expect <- function(prompt, memory, base, seed) {
  description <- sub("^Consider (.*?)\\. You are not given.*$", "\\1", prompt)
  if (is.null(memory[[description]])) {
    set.seed(sum(utf8ToInt(description)) + seed)
    memory[[description]] <- base + stats::rnorm(length(base), 0, 0.5)
  }
  noisy <- memory[[description]] + stats::rnorm(length(base), 0, 0.2)
  probability <- round(100 * stats::plogis(noisy))
  lapply(probability, function(p) list(present = stats::runif(1) < p / 100, probability = p))
}

# With text: finds a category when its heading pattern occurs; otherwise says present with
# probability leak x belief. The belief is the one held about this document, if the mock has seen
# its description (recognised by the capitalised names it contains).
mock_read <- function(prompt, categories, memory, base, leak) {
  text <- sub("(?s)^.*<text>(.*)</text>.*$", "\\1", prompt, perl = TRUE)
  belief <- base
  for (description in ls(memory)) {
    capitalised <- gregexpr("\\b[A-Z][a-z]{3,}\\b", description)
    names_used <- unique(regmatches(description, capitalised)[[1]])
    in_text <- vapply(names_used, grepl, TRUE, x = text, ignore.case = TRUE)
    if (length(names_used) && all(in_text)) {
      belief <- memory[[description]]
    }
  }
  lapply(seq_along(belief), function(i) {
    pattern <- categories$heading[i]
    found <- !is.na(pattern) && grepl(pattern, text, ignore.case = TRUE, perl = TRUE)
    chance <- if (found) 0.97 else leak * stats::plogis(belief[i])
    list(present = stats::runif(1) < chance)
  })
}

# Called at the start of a function: puts the session's random seed back when that function ends.
keep_user_seed <- function(env = parent.frame()) {
  old_seed <- get0(".Random.seed", envir = globalenv(), inherits = FALSE)
  restore <- function() {
    if (is.null(old_seed)) {
      suppressWarnings(rm(".Random.seed", envir = globalenv()))
    } else {
      assign(".Random.seed", old_seed, envir = globalenv())
    }
  }
  do.call(on.exit, list(call("restore"), add = TRUE), envir = env)
  assign("restore", restore, envir = env)
}
