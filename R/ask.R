#' Send the questions to one or more models
#'
#' Answers are appended to a JSON-lines file as they arrive, one line per call, with the model's
#' settings, the system prompt, tokens, time and the package version. The file is the record of
#' the run. If a run stops, call `ask_models()` again with the same file: calls that already have
#' an answer are skipped and calls that failed are tried again.
#'
#' The system prompt depends on the question. With a text, the model is told to answer only from
#' the text; without a text it is not, because telling a model to use only a text it was not given
#' makes many models refuse to answer.
#'
#' @param items Output of [expectation_items()] and/or [reading_items()], bound with
#'   [dplyr::bind_rows()].
#' @param models A model (see [models]) or a list of models.
#' @param file Path of the `.jsonl` file for the answers.
#' @param workers Calls in parallel, in forked processes (always 1 on Windows). Keep 1 for a local
#'   model that answers one request at a time.
#' @param quiet If `TRUE`, no progress messages.
#' @return The answers as read by [read_answers()], invisibly.
#' @seealso [estimate_load()] to see the size of a run before starting it.
#' @examples
#' m <- model_mock(desta_core, c(dispute_settlement = 0.9))
#' items <- expectation_items(toy_agreements[1:2, ], desta_core, reps = 1)
#' f <- tempfile(fileext = ".jsonl")
#' ans <- ask_models(items, m, f)
#' head(ans)
#' @export
ask_models <- function(items, models, file, workers = 1, quiet = FALSE) {
  check_df(items, c("item", "doc", "condition", "wording", "prompt"), "items", unique_id = FALSE)
  if (anyDuplicated(items$item)) cli::cli_abort("{.field item} in {.arg items} must be unique.")
  if (inherits(models, "absentia_model")) models <- list(models)
  if (!is.list(models) || !length(models) || !all(vapply(models, inherits, TRUE, "absentia_model"))) {
    cli::cli_abort("{.arg models} must be a model made with {.fn model_ollama} and friends, or a list of them.")
  }
  labels <- vapply(models, `[[`, "", "name")
  if (anyDuplicated(labels)) {
    cli::cli_abort("Two models share the label {.val {labels[duplicated(labels)]}}; set {.arg label}.")
  }
  if (!rlang::is_string(file)) cli::cli_abort("{.arg file} must be a single path.")
  if (!dir.exists(dirname(file))) cli::cli_abort("The folder {.path {dirname(file)}} does not exist.")
  warn_context(items, models, quiet)

  done <- character()
  if (file.exists(file)) {
    a <- read_raw(file)
    done <- a$key[!startsWith(a$response, "__ERROR__")]
  }
  todo <- tidyr::expand_grid(m = seq_along(models), i = seq_len(nrow(items)))
  todo$key <- paste(labels[todo$m], items$item[todo$i], sep = "|")
  todo <- todo[!todo$key %in% done, ]
  if (!quiet) cli::cli_inform("{nrow(todo)} call{?s} to make ({length(done)} already answered).")
  if (!nrow(todo)) return(invisible(read_answers(file)))
  if (.Platform$OS.type == "windows") workers <- 1L

  one <- function(r) {
    m <- models[[todo$m[r]]]
    it <- items[todo$i[r], ]
    sys <- system_prompt(it$prompt)
    t0 <- Sys.time()
    res <- tryCatch(m$call(sys, it$prompt),
                    error = function(e) list(text = paste("__ERROR__", conditionMessage(e)), finish = "error"))
    if (!nzchar(res$text %||% "")) res$text <- "__ERROR__ empty answer"
    rec <- list(
      key = todo$key[r], model = m$name, item = it$item, doc = it$doc, version = it$version %||% NA,
      condition = it$condition, wording = it$wording, rep = it$rep %||% 1L,
      response = res$text, finish = res$finish %||% NA, tokens_in = res$tokens_in %||% NA,
      tokens_out = res$tokens_out %||% NA,
      seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 2),
      time = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), system = sys,
      settings = m$settings, absentia = as.character(utils::packageVersion("absentia"))
    )
    as.character(jsonlite::toJSON(rec, auto_unbox = TRUE, null = "null", na = "null"))
  }
  chunks <- split(seq_len(nrow(todo)), ceiling(seq_len(nrow(todo)) / max(1L, workers * 4L)))
  if (!quiet) cli::cli_progress_bar("Asking", total = nrow(todo))
  for (ch in chunks) {
    lines <- if (workers > 1) unlist(parallel::mclapply(ch, one, mc.cores = workers)) else vapply(ch, one, "")
    cat(lines, file = file, sep = "\n", append = TRUE)
    if (!quiet) cli::cli_progress_update(inc = length(ch))
  }
  if (!quiet) cli::cli_progress_done()
  report_run(file, quiet)
  invisible(read_answers(file))
}

system_prompt <- function(prompt) {
  if (grepl("<text>", prompt, fixed = TRUE)) {
    "You are a careful research assistant. Answer only on the basis of the text provided."
  } else {
    "You are a careful research assistant."
  }
}

warn_context <- function(items, models, quiet) {
  longest <- max(nchar(items$prompt)) / 4 + 500
  for (m in models) {
    ctx <- m$settings$num_ctx
    if (!is.null(ctx) && longest > ctx) {
      cli::cli_warn(c(
        "The longest prompt needs about {round(longest)} tokens, but {.val {m$name}} has {.arg num_ctx} = {ctx}.",
        i = "Ollama cuts longer prompts without an error.",
        i = "Raise {.arg num_ctx}, or send excerpts ({.arg excerpt} in {.fn ablate_docs})."
      ))
    }
  }
}

report_run <- function(file, quiet) {
  a <- read_raw(file)
  a <- a[!duplicated(a$key, fromLast = TRUE), ]
  err <- startsWith(a$response, "__ERROR__")
  cut <- vapply(a$rec, function(x) (x$finish %||% "") %in% c("length", "max_tokens"), TRUE)
  if (any(err)) {
    cli::cli_warn(c("{sum(err)} call{?s} failed or came back empty; run {.fn ask_models} again to retry {?it/them}.",
                    i = "First error: {.val {substr(a$response[err][1], 11, 200)}}"))
  }
  if (any(cut)) {
    cli::cli_warn(c("{sum(cut)} answer{?s} stopped at the token limit.",
                    i = "Raise {.arg max_tokens}, or switch off thinking ({.code think = FALSE} for Ollama)."))
  }
  if (!quiet && !any(err) && !any(cut)) cli::cli_inform(c(v = "All {nrow(a)} calls answered."))
}

read_raw <- function(file) {
  l <- readLines(file, warn = FALSE)
  l <- l[nzchar(l)]
  if (!length(l)) return(tibble::tibble(key = character(), time = character(), response = character(), rec = list()))
  r <- lapply(l, jsonlite::fromJSON, simplifyVector = FALSE)
  tibble::tibble(key = vapply(r, function(x) x$key %||% "", ""),
                 time = vapply(r, function(x) x$time %||% "", ""),
                 response = vapply(r, function(x) x$response %||% "", ""), rec = r)
}

#' Read the answers into a table
#'
#' One row per model, call and provision, with the yes/no answer, the probability (questions
#' without text) and what the answer claims. `says_present` is `TRUE` when the model says the
#' provision is in the document ("contains: yes" or "lacks: no"); `p_present` is the probability
#' that it is. For each call the last answer that is not an error counts.
#'
#' @param file The `.jsonl` file written by [ask_models()].
#' @return A tibble with columns `model`, `doc`, `version`, `condition`, `wording`, `rep`,
#'   `provision`, `answer`, `probability`, `evidence`, `says_present` and `p_present`.
#' @seealso [as_answers()] to bring answers collected elsewhere into this form.
#' @export
read_answers <- function(file) {
  if (!file.exists(file)) cli::cli_abort("No file {.path {file}}.")
  a <- read_raw(file)
  a <- a[!startsWith(a$response, "__ERROR__"), ]
  a <- a[order(a$time), ]
  a <- a[!duplicated(a$key, fromLast = TRUE), ]
  out <- lapply(a$rec, function(x) {
    j <- parse_json_answer(x$response)
    if (is.null(j)) return(NULL)
    tibble::tibble(model = x$model, doc = as.character(x$doc), version = x$version %||% NA_character_,
                   condition = x$condition, wording = x$wording, rep = as.integer(x$rep %||% 1L),
                   provision = names(j),
                   answer = vapply(j, function(v) tolower(as.character(v$answer %||% NA)), ""),
                   probability = vapply(j, function(v) suppressWarnings(as.numeric(v$probability %||% NA)), 0),
                   evidence = vapply(j, function(v) as.character(v$evidence %||% NA), ""))
  })
  unparsed <- sum(vapply(out, is.null, TRUE))
  if (unparsed) cli::cli_warn("{unparsed} answer{?s} could not be read as JSON and {?was/were} left out.")
  finish_answers(dplyr::bind_rows(out))
}

#' Use answers collected elsewhere
#'
#' Turns a table of answers from another pipeline into the form [presumption_profile()] and
#' [disguise_test()] expect, and adds `says_present` and `p_present`.
#'
#' @param data A data frame with `model`, `doc`, `condition` (`"expect"` for questions without
#'   text, `"read"` with text), `wording` (`"contains"` or `"lacks"`), `provision` and `answer`
#'   (`"yes"`/`"no"`); optionally `probability` (0-100, the probability that the answer is yes),
#'   `version` and `rep`.
#' @return A tibble like the output of [read_answers()].
#' @examples
#' as_answers(data.frame(model = "m", doc = "a1", condition = "expect", wording = "lacks",
#'                       provision = "anti_dumping", answer = "no", probability = 10))
#' @export
as_answers <- function(data) {
  check_df(data, c("model", "doc", "condition", "wording", "provision", "answer"), "data", unique_id = FALSE)
  if (!all(data$condition %in% c("expect", "read"))) {
    cli::cli_abort("{.field condition} must be {.val expect} or {.val read}.")
  }
  check_wordings(data$wording)
  d <- tibble::as_tibble(data)
  d$doc <- as.character(d$doc)
  d$answer <- tolower(as.character(d$answer))
  for (k in c("version", "probability", "evidence")) if (!k %in% names(d)) d[[k]] <- NA
  if (!"rep" %in% names(d)) d$rep <- 1L
  finish_answers(d)
}

finish_answers <- function(d) {
  if (!nrow(d)) return(d)
  d$answer[!d$answer %in% c("yes", "no")] <- NA
  d$probability <- suppressWarnings(as.numeric(d$probability))
  d$says_present <- ifelse(d$wording == "contains", d$answer == "yes", d$answer == "no")
  d$p_present <- ifelse(d$wording == "contains", d$probability, 100 - d$probability)
  d
}

parse_json_answer <- function(r) {
  j <- tryCatch(jsonlite::fromJSON(sub("(?s)^.*?(\\{.*\\}).*$", "\\1", r, perl = TRUE), simplifyVector = FALSE),
                error = function(e) NULL)
  if (is.null(j) || !is.list(j) || is.null(names(j))) return(NULL)
  j <- j[vapply(j, is.list, TRUE)]
  if (!length(j)) NULL else j
}
