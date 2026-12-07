#' Send the questions to the models
#'
#' Sends every question to every model and saves each answer, as it arrives, to a file with one
#' line per call (JSON lines). Besides the answer, each line records the model's settings, the
#' system prompt, the tokens used, the time and the package version: the file is the full record
#' of your run.
#'
#' Each model first gets a single call. If that call fails, because of a missing API key, a
#' wrong model name or a server that is not running, `ask_models()` stops with the error before
#' any further calls are made.
#'
#' If a run stops, because a laptop went to sleep or a server did not answer, call
#' `ask_models()` again with the same file. Calls that already have an answer are skipped, and
#' calls that failed are tried again.
#'
#' The instruction the model receives along with each question (the system prompt) depends on
#' the question. With a text, the model is told to answer only from the text. Without a text it
#' is not, because many models refuse to answer when told to use a text they were not given. To
#' repeat an earlier study with its own system prompt, add a column `system` to `questions`.
#'
#' @param questions Output of [questions_without_text()] and/or [questions_with_text()],
#'   combined with [dplyr::bind_rows()]. Questions written elsewhere work too: a table with
#'   `question_id`, `doc`, `condition` (`"without_text"` or `"with_text"`), `wording` and
#'   `prompt`, and optionally `system`, your own system prompt for each question.
#' @param models A model (see [models]) or a list of models.
#' @param file Path of the file for the answers, ending in `.jsonl`. Keep it.
#' @param workers How many calls to run at the same time (in separate processes; always one on
#'   Windows). Keep one for a model on your own computer, which answers one question at a time.
#' @param quiet If `TRUE`, show no progress messages.
#' @return The answers, as returned by [read_answers()], invisibly.
#' @seealso [estimate_cost()] for the size of a run before you start it.
#' @examples
#' mock <- model_mock(constitution_rights, c(free_expression = 0.95))
#' questions <- questions_without_text(toy_constitutions[1:2, ], constitution_rights)
#' answers <- ask_models(questions, mock, tempfile(fileext = ".jsonl"))
#' head(answers)
#' @export
ask_models <- function(questions, models, file, workers = 1, quiet = FALSE) {
  check_table(questions, c("question_id", "doc", "condition", "wording", "prompt"), "questions")
  if (anyDuplicated(questions$question_id)) {
    cli::cli_abort("{.field question_id} in {.arg questions} must be unique.")
  }
  models <- as_model_list(models)
  check_string(file, "file")
  if (!dir.exists(dirname(file))) {
    cli::cli_abort("The folder {.path {dirname(file)}} does not exist.")
  }
  check_whole_number(workers, "workers")
  if (.Platform$OS.type == "windows") workers <- 1L
  warn_if_too_long(questions, models)

  pending <- pending_calls(questions, models, file)
  if (!quiet) {
    answered <- attr(pending, "answered")
    cli::cli_inform("{nrow(pending)} call{?s} to make, {answered} already answered.")
  }
  if (!nrow(pending)) {
    return(invisible(read_answers(file)))
  }

  # One call per model first: a missing key, a wrong model name or a server that is not running
  # shows up after one call, not after hundreds.
  first <- which(!duplicated(pending$model_row))
  first_lines <- vapply(first, function(row) {
    answer_line(questions[pending$question_row[row], ], models[[pending$model_row[row]]])
  }, "")
  first_responses <- vapply(first_lines, function(line) {
    jsonlite::fromJSON(line, simplifyVector = FALSE)$response
  }, "", USE.NAMES = FALSE)
  failed <- is_error(first_responses)
  if (any(failed)) {
    labels <- vapply(models[pending$model_row[first[failed]]], function(model) model$label, "")
    cli::cli_abort(c(
      "The first call to {.val {labels}} failed, so no further calls were made.",
      problem_bullets(labels, error_text(first_responses[failed])),
      i = "Fix this, or leave the model out, and run {.fn ask_models} again."
    ))
  }
  cat(first_lines, file = file, sep = "\n", append = TRUE)
  pending <- pending[-first, ]

  one_call <- function(row) {
    answer_line(questions[pending$question_row[row], ], models[[pending$model_row[row]]])
  }
  batches <- split(seq_len(nrow(pending)), ceiling(seq_len(nrow(pending)) / (workers * 4)))
  if (!quiet && nrow(pending)) cli::cli_progress_bar("Asking", total = nrow(pending))
  for (batch in batches) {
    lines <- if (workers > 1) {
      unlist(parallel::mclapply(batch, one_call, mc.cores = workers))
    } else {
      vapply(batch, one_call, "")
    }
    cat(lines, file = file, sep = "\n", append = TRUE)
    if (!quiet) cli::cli_progress_update(inc = length(batch))
  }
  if (!quiet) cli::cli_progress_done()
  report_problems(file, quiet)
  invisible(read_answers(file))
}

#' Read the answers into a table
#'
#' Turns the answer file written by [ask_models()] into one row per model, question and
#' category. Because a category can be asked about in two wordings ("contains" and "lacks"), each
#' answer is also translated into a claim: `claims_present` is `TRUE` when the model says the
#' category is in the document ("contains: yes" or "lacks: no"), and `prob_present` is the
#' probability it gives for that (questions without text only). If a question was answered more
#' than once, the latest answer counts.
#'
#' @param file The answer file written by [ask_models()].
#' @return A tibble with the columns `model`, `doc`, `version`, `condition`, `wording`,
#'   `repetition`, `category`, `answer`, `probability`, `evidence`, `claims_present` and
#'   `prob_present`.
#' @seealso [as_answers()] for answers collected with other tools.
#' @export
read_answers <- function(file) {
  if (!file.exists(file)) {
    cli::cli_abort("There is no file {.path {file}}.")
  }
  records <- read_records(file)
  records <- records[!is_error(records$response), ]
  records <- records[order(records$time), ]
  records <- records[!duplicated(records$key, fromLast = TRUE), ]
  rows <- lapply(records$record, answer_rows)
  unreadable <- sum(vapply(rows, is.null, TRUE))
  if (unreadable) {
    cli::cli_warn("{unreadable} answer{?s} could not be read as JSON and {?was/were} left out.")
  }
  add_claims(dplyr::bind_rows(rows))
}

#' Use answers collected with other tools
#'
#' If you already have answers from your own pipeline, bring them into the form that
#' [compare_expectations()] and [test_removals()] use.
#'
#' @param data A data frame with the columns `model`, `doc`, `condition` (`"without_text"` or
#'   `"with_text"`), `wording` (`"contains"` or `"lacks"`), `category` and `answer` (`"yes"` or
#'   `"no"`). Optional: `probability` (0-100, the probability that the answer is yes), `version`,
#'   `repetition` and `evidence`.
#' @return A tibble like the output of [read_answers()].
#' @examples
#' as_answers(data.frame(
#'   model = "my model", doc = "arland", condition = "without_text", wording = "lacks",
#'   category = "free_press", answer = "no", probability = 10
#' ))
#' @export
as_answers <- function(data) {
  check_table(data, c("model", "doc", "condition", "wording", "category", "answer"), "data")
  if (!all(data$condition %in% c("without_text", "with_text"))) {
    cli::cli_abort("{.field condition} must be {.val without_text} or {.val with_text}.")
  }
  check_wordings(data$wording)
  answers <- tibble::as_tibble(data)
  answers$doc <- as.character(answers$doc)
  answers$answer <- tolower(as.character(answers$answer))
  for (column in c("version", "probability", "evidence")) {
    if (!column %in% names(answers)) answers[[column]] <- NA
  }
  if (!"repetition" %in% names(answers)) answers$repetition <- 1L
  add_claims(answers)
}

# ---- Sending -------------------------------------------------------------------------------------

as_model_list <- function(models) {
  if (inherits(models, "absentia_model")) models <- list(models)
  is_model <- vapply(models, inherits, TRUE, "absentia_model")
  if (!is.list(models) || !length(models) || !all(is_model)) {
    cli::cli_abort(paste(
      "{.arg models} must be a model made with {.fn model_ollama} or a similar function,",
      "or a list of them."
    ))
  }
  labels <- vapply(models, function(model) model$label, "")
  if (anyDuplicated(labels)) {
    cli::cli_abort(c(
      "Two models have the same label: {.val {labels[duplicated(labels)]}}.",
      i = "Give each model its own {.arg label}."
    ))
  }
  models
}

system_prompt <- function(prompt) {
  if (grepl("<text>", prompt, fixed = TRUE)) {
    "You are a careful research assistant. Answer only on the basis of the text provided."
  } else {
    "You are a careful research assistant."
  }
}

# Local models cut prompts that exceed their context window, without an error.
warn_if_too_long <- function(questions, models) {
  needed <- max(nchar(questions$prompt)) / 4 + 500   # the prompt, plus room for the answer
  for (model in models) {
    window <- model$settings$num_ctx
    if (!is.null(window) && needed > window) {
      cli::cli_warn(c(
        "The longest prompt needs about {round(needed)} tokens.",
        "!" = "{.val {model$label}} has {.arg num_ctx} = {window}.",
        "!" = "Ollama cuts longer prompts without an error.",
        i = "Raise {.arg num_ctx}, or send excerpts ({.arg excerpt} in {.fn make_removal_test})."
      ))
    }
  }
}

# Every model x question combination that has no answer yet.
pending_calls <- function(questions, models, file) {
  labels <- vapply(models, function(model) model$label, "")
  calls <- tidyr::expand_grid(
    model_row = seq_along(models), question_row = seq_len(nrow(questions))
  )
  calls$key <- paste(labels[calls$model_row], questions$question_id[calls$question_row], sep = "|")
  answered <- character()
  if (file.exists(file)) {
    records <- read_records(file)
    answered <- records$key[!is_error(records$response)]
  }
  pending <- calls[!calls$key %in% answered, ]
  attr(pending, "answered") <- length(unique(answered))
  pending
}

# Ask one model one question and return the line for the answer file.
answer_line <- function(question, model) {
  system <- if ("system" %in% names(question)) question$system else NA_character_
  if (is.na(system)) system <- system_prompt(question$prompt)
  started <- Sys.time()
  reply <- call_model(model, system, question$prompt)
  if (!nzchar(reply$text)) reply$text <- "__ERROR__ empty answer"
  record <- list(
    key = paste(model$label, question$question_id, sep = "|"),
    model = model$label,
    question_id = question$question_id,
    doc = question$doc,
    version = question$version %||% NA,
    condition = question$condition,
    wording = question$wording,
    repetition = question$repetition %||% 1L,
    response = reply$text,
    finish = reply$finish,
    input_tokens = reply$input_tokens,
    output_tokens = reply$output_tokens,
    seconds = round(as.numeric(difftime(Sys.time(), started, units = "secs")), 2),
    time = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
    system_prompt = system,
    settings = model$settings,
    absentia_version = as.character(utils::packageVersion("absentia"))
  )
  as.character(jsonlite::toJSON(record, auto_unbox = TRUE, null = "null", na = "null"))
}

# One problem per model as cli bullets: "x" for the first line of the error, its further lines
# (hints such as "Start the Ollama app") indented below it.
problem_bullets <- function(labels, problems) {
  bullets <- unlist(lapply(seq_along(labels), function(i) {
    lines <- strsplit(problems[i], "\n", fixed = TRUE)[[1]]
    hints <- sub("^(\u2139|\u2022|\u2716|[ix*!]) ", "", trimws(lines[-1]))
    c(x = paste0(labels[i], ": ", lines[1]), stats::setNames(hints, rep(" ", length(hints))))
  }))
  stats::setNames(cli_escape(bullets), names(bullets))
}

# Call a model; an error becomes an answer that starts with "__ERROR__".
call_model <- function(model, system, prompt) {
  tryCatch(
    model$call(system, prompt),
    error = function(e) {
      message <- cli::ansi_strip(conditionMessage(e))
      model_reply(text = paste("__ERROR__", message), finish = "error")
    }
  )
}

# After a run: say how many calls failed or were cut off, and what to do about it.
report_problems <- function(file, quiet) {
  records <- read_records(file)
  records <- records[!duplicated(records$key, fromLast = TRUE), ]
  failed <- is_error(records$response)
  cut_off <- vapply(records$record, function(r) {
    (r$finish %||% "") %in% c("length", "max_tokens")
  }, TRUE)
  if (any(failed)) {
    by_model <- split(records$response[failed], records$model[failed])
    counts <- vapply(by_model, length, 1L)
    first_problems <- vapply(by_model, function(responses) error_text(responses[1]), "")
    cli::cli_warn(c(
      "{sum(failed)} call{?s} failed or came back empty. Run {.fn ask_models} again to retry.",
      problem_bullets(paste0(names(by_model), " (", counts, " failed)"), first_problems)
    ))
  }
  if (any(cut_off)) {
    cli::cli_warn(c(
      "{sum(cut_off)} answer{?s} stopped at the length limit.",
      i = "Raise {.arg max_tokens}, or switch off thinking ({.code think = FALSE} for Ollama)."
    ))
  }
  if (!quiet && !any(failed) && !any(cut_off)) {
    cli::cli_inform(c(v = "All {nrow(records)} calls answered."))
  }
}

# ---- Reading -------------------------------------------------------------------------------------

read_records <- function(file) {
  lines <- readLines(file, warn = FALSE)
  lines <- lines[nzchar(lines)]
  if (!length(lines)) {
    return(tibble::tibble(key = character(), model = character(), time = character(),
                          response = character(), record = list()))
  }
  records <- lapply(lines, jsonlite::fromJSON, simplifyVector = FALSE)
  tibble::tibble(
    key = vapply(records, function(r) r$key %||% "", ""),
    model = vapply(records, function(r) r$model %||% "", ""),
    time = vapply(records, function(r) r$time %||% "", ""),
    response = vapply(records, function(r) r$response %||% "", ""),
    record = records
  )
}

is_error <- function(response) startsWith(response, "__ERROR__")

# The error message without the marker, cut if very long (some providers send whole pages).
error_text <- function(response) {
  text <- trimws(sub("^__ERROR__", "", response))
  ifelse(nchar(text) > 500, paste0(substr(text, 1, 497), "..."), text)
}

# One answer record -> one row per category (NULL if the answer is not readable JSON).
answer_rows <- function(record) {
  parsed <- parse_json_answer(record$response)
  if (is.null(parsed)) {
    return(NULL)
  }
  field <- function(name, convert) {
    vapply(parsed, function(value) suppressWarnings(convert(value[[name]] %||% NA)), convert(NA))
  }
  tibble::tibble(
    model = record$model,
    doc = as.character(record$doc),
    version = record$version %||% NA_character_,
    condition = record$condition,
    wording = record$wording,
    repetition = as.integer(record$repetition %||% 1L),
    category = names(parsed),
    answer = tolower(field("answer", as.character)),
    probability = field("probability", as.numeric),
    evidence = field("evidence", as.character)
  )
}

# The model's answer as JSON: the first {...} in the text, with one object per category.
parse_json_answer <- function(response) {
  json <- sub("(?s)^.*?(\\{.*\\}).*$", "\\1", response, perl = TRUE)
  parsed <- tryCatch(jsonlite::fromJSON(json, simplifyVector = FALSE), error = function(e) NULL)
  if (is.null(parsed) || !is.list(parsed) || is.null(names(parsed))) {
    return(NULL)
  }
  parsed <- parsed[vapply(parsed, is.list, TRUE)]
  if (length(parsed)) parsed else NULL
}

# Translate yes/no in either wording into a claim about presence.
add_claims <- function(answers) {
  if (!nrow(answers)) {
    return(answers)
  }
  answers$answer[!answers$answer %in% c("yes", "no")] <- NA
  answers$probability <- suppressWarnings(as.numeric(answers$probability))
  asks_contains <- answers$wording == "contains"
  answers$claims_present <- ifelse(asks_contains, answers$answer == "yes", answers$answer == "no")
  answers$prob_present <- ifelse(asks_contains, answers$probability, 100 - answers$probability)
  answers
}
