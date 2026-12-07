#' Send the questions to one or more models
#'
#' Answers are appended to a JSON-lines file as they come in, one line per call, with the model's
#' settings, the system prompt, tokens and time. If the run stops, call it again with the same file:
#' calls that already have an answer are skipped, calls that failed are tried again.
#'
#' The system prompt depends on the question: with a text, the model is told to answer only from the
#' text; without a text, it is not (telling it to use only a text it was not given makes many models
#' refuse to answer).
#'
#' @param items Output of [expectation_items()] and/or [reading_items()].
#' @param models A model from [models], or a list of them.
#' @param file Where the answers go (`.jsonl`). Keep it: it is the record of the run.
#' @param workers Calls in parallel (forked processes; 1 on Windows). Use 1 for a local model that
#'   handles one request at a time.
#' @param quiet Suppress progress messages.
#' @return The answers, parsed by [read_answers()] (invisibly).
#' @export
ask_models <- function(items, models, file, workers = 1, quiet = FALSE) {
  if (inherits(models, "absentia_model")) models <- list(models)
  done <- if (file.exists(file)) {
    a <- read_raw(file)
    a$key[!startsWith(a$response, "__ERROR__")]
  } else character()
  todo <- tidyr::expand_grid(m = seq_along(models), i = seq_len(nrow(items)))
  todo$key <- paste(vapply(models, `[[`, "", "name")[todo$m], items$item[todo$i], sep = "|")
  todo <- todo[!todo$key %in% done, ]
  if (!quiet) message(nrow(todo), " calls to make (", length(done), " already answered)")
  if (.Platform$OS.type == "windows") workers <- 1
  chunks <- split(seq_len(nrow(todo)), ceiling(seq_len(nrow(todo)) / max(1, workers * 4)))
  n_done <- 0
  for (ch in chunks) {
    one <- function(r) {
      m <- models[[todo$m[r]]]; it <- items[todo$i[r], ]
      sys <- system_prompt(it$prompt)
      t0 <- Sys.time()
      res <- tryCatch(m$call(sys, it$prompt),
                      error = function(e) list(text = paste("__ERROR__", conditionMessage(e)), finish = "error"))
      if (!nzchar(res$text %||% "")) res$text <- "__ERROR__ empty answer"
      as.character(jsonlite::toJSON(c(
        list(key = todo$key[r], model = m$name, item = it$item, doc = it$doc,
             version = it$version %||% NA, condition = it$condition, wording = it$wording, rep = it$rep,
             response = res$text, finish = res$finish %||% NA, tokens_in = res$tokens_in %||% NA,
             tokens_out = res$tokens_out %||% NA,
             seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 2),
             time = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"), system = sys,
             settings = m$settings, absentia = as.character(utils::packageVersion("absentia")))),
        auto_unbox = TRUE, null = "null", na = "null"))
    }
    lines <- if (workers > 1) unlist(parallel::mclapply(ch, one, mc.cores = workers)) else vapply(ch, one, "")
    cat(lines, file = file, sep = "\n", append = TRUE)
    n_done <- n_done + length(ch)
    if (!quiet) message("  ", n_done, "/", nrow(todo))
  }
  invisible(read_answers(file))
}

system_prompt <- function(prompt) {
  if (grepl("<text>", prompt, fixed = TRUE))
    "You are a careful research assistant. Answer only on the basis of the text provided."
  else "You are a careful research assistant."
}

read_raw <- function(file) {
  l <- readLines(file, warn = FALSE); l <- l[nzchar(l)]
  if (!length(l)) return(tibble::tibble(key = character(), response = character()))
  r <- lapply(l, jsonlite::fromJSON, simplifyVector = FALSE)
  tibble::tibble(key = vapply(r, function(x) x$key %||% "", ""),
                 time = vapply(r, function(x) x$time %||% "", ""),
                 response = vapply(r, function(x) x$response %||% "", ""), rec = r)
}

#' Read the answers into a table
#'
#' One row per model, item and provision: the yes/no answer, the probability (questions without
#' text), and what the answer claims: `says_present` is `TRUE` when the model says the provision is
#' in the document ("contains: yes" or "lacks: no"); `p_present` is the probability that it is.
#' For each call the last answer that is not an error counts.
#'
#' @param file The `.jsonl` file written by [ask_models()].
#' @return A tibble.
#' @export
read_answers <- function(file) {
  a <- read_raw(file)
  a <- a[!startsWith(a$response, "__ERROR__"), ]
  a <- a[order(a$time), ]; a <- a[!duplicated(a$key, fromLast = TRUE), ]
  out <- lapply(a$rec, function(x) {
    j <- parse_json_answer(x$response)
    if (is.null(j)) return(NULL)
    tibble::tibble(model = x$model, doc = x$doc, version = x$version %||% NA_character_,
                   condition = x$condition, wording = x$wording, rep = x$rep %||% 1L, provision = names(j),
                   answer = vapply(j, function(v) tolower(as.character(v$answer %||% NA)), ""),
                   probability = vapply(j, function(v) suppressWarnings(as.numeric(v$probability %||% NA)), 0),
                   evidence = vapply(j, function(v) as.character(v$evidence %||% NA), ""))
  })
  d <- dplyr::bind_rows(out)
  if (!nrow(d)) return(d)
  d$answer[!d$answer %in% c("yes", "no")] <- NA
  d$says_present <- ifelse(d$wording == "contains", d$answer == "yes", d$answer == "no")
  d$p_present <- ifelse(d$wording == "contains", d$probability, 100 - d$probability)
  d
}

parse_json_answer <- function(r) {
  j <- tryCatch(jsonlite::fromJSON(sub("(?s)^.*?(\\{.*\\}).*$", "\\1", r, perl = TRUE), simplifyVector = FALSE),
                error = function(e) NULL)
  if (is.null(j) || !is.list(j) || is.null(names(j))) return(NULL)
  j[vapply(j, is.list, TRUE)]
}
