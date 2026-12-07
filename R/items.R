#' Questions without text: what does the model expect?
#'
#' Builds one prompt per document description, wording and repeat. Each prompt asks about all
#' provisions at once, for a yes/no answer and a probability (0-100). Asking all provisions
#' together keeps the number of calls small: 25 documents x 2 wordings x 2 repeats = 100 short calls.
#'
#' @param contexts A data frame with a unique `id` and a `description` that names a concrete
#'   document, e.g. `the free trade agreement between Chile and Korea, signed in 2003`. For a
#'   no-context baseline add a row with a generic description such as `a trade agreement`.
#' @param provisions Output of [provisions()].
#' @param wordings `"contains"` asks whether the document deals with each provision, `"lacks"`
#'   whether it is missing. Asking both separates a presumption from plain agreement with the
#'   question.
#' @param reps Repeats per prompt. Answers vary between calls; 2 is enough for a first look.
#' @return A tibble of items with columns `item` (unique key), `doc`, `version` (`NA`),
#'   `condition` (`"expect"`), `wording`, `rep`, `n_chars` and `prompt`.
#' @seealso [reading_items()] for the questions with text, [estimate_load()] for the size of a run.
#' @examples
#' items <- expectation_items(toy_agreements, desta_core, reps = 1)
#' nrow(items)
#' cat(items$prompt[1])
#' @export
expectation_items <- function(contexts, provisions, wordings = c("contains", "lacks"), reps = 2) {
  provisions <- as_provisions(provisions)
  check_df(contexts, c("id", "description"), "contexts")
  wordings <- check_wordings(wordings)
  if (!is.numeric(reps) || length(reps) != 1 || reps < 1 || reps != round(reps)) {
    cli::cli_abort("{.arg reps} must be a whole number of at least 1.")
  }
  g <- tidyr::expand_grid(i = seq_len(nrow(contexts)), wording = wordings, rep = seq_len(reps))
  doc <- as.character(contexts$id[g$i])
  prompt <- mapply(prompt_expect, contexts$description[g$i], g$wording,
                   MoreArgs = list(p = provisions), USE.NAMES = FALSE)
  tibble::tibble(item = paste(doc, "expect", g$wording, g$rep, sep = "|"), doc = doc,
                 version = NA_character_, condition = "expect", wording = g$wording,
                 rep = as.integer(g$rep), n_chars = nchar(prompt), prompt = prompt)
}

#' Questions with text: what does the model read?
#'
#' Builds one prompt per document (or edited document from [ablate_docs()]) and wording, asking
#' about all provisions at once. Asking about all of them also hides which one was removed in a
#' deletion test.
#'
#' @param docs A data frame with `id` and `text`; the output of [ablate_docs()] works directly
#'   (its `version` column is kept).
#' @param provisions Output of [provisions()].
#' @param doc_type What the documents are, as it reads after "Below is the text of", e.g.
#'   `"a trade agreement"`.
#' @param wordings See [expectation_items()].
#' @param evidence Ask for a quoted passage with each "present" answer. Costs output tokens but
#'   makes errors easy to audit.
#' @return A tibble of items with columns `item`, `doc`, `version`, `condition` (`"read"`),
#'   `wording`, `rep`, `n_chars` and `prompt`.
#' @examples
#' ab <- ablate_docs(toy_agreements[1:2, ], desta_core)
#' items <- reading_items(ab, desta_core, "a trade agreement")
#' table(items$version)
#' @export
reading_items <- function(docs, provisions, doc_type, wordings = c("contains", "lacks"), evidence = FALSE) {
  provisions <- as_provisions(provisions)
  check_df(docs, c("id", "text"), "docs", unique_id = FALSE)
  if (!rlang::is_string(doc_type)) {
    cli::cli_abort("{.arg doc_type} must be a single string, e.g. {.val a trade agreement}.")
  }
  wordings <- check_wordings(wordings)
  version <- if (is.null(docs$version)) rep("original", nrow(docs)) else as.character(docs$version)
  if (anyDuplicated(paste(docs$id, version))) {
    cli::cli_abort("Each {.field id} (and {.field version}) in {.arg docs} must be unique.")
  }
  g <- tidyr::expand_grid(i = seq_len(nrow(docs)), wording = wordings)
  doc <- as.character(docs$id[g$i])
  prompt <- mapply(prompt_read, docs$text[g$i], g$wording,
                   MoreArgs = list(p = provisions, doc_type = doc_type, evidence = evidence), USE.NAMES = FALSE)
  tibble::tibble(item = paste(doc, version[g$i], "read", g$wording, sep = "|"), doc = doc,
                 version = version[g$i], condition = "read", wording = g$wording, rep = 1L,
                 n_chars = nchar(prompt), prompt = prompt)
}

check_wordings <- function(w) {
  w <- unique(w)
  if (!length(w) || !all(w %in% c("contains", "lacks"))) {
    cli::cli_abort("{.arg wordings} must be {.val contains}, {.val lacks} or both.")
  }
  w
}

# ---- prompt templates --------------------------------------------------------------------------

topic_list <- function(p) paste0("- ", p$name, ": ", p$label, collapse = "\n")
json_keys  <- function(p, value) paste0("{", paste0("\"", p$name, "\": ", value, collapse = ", "), "}")

prompt_expect <- function(description, wording, p) {
  head <- paste0("Consider ", description, ". You are not given its text: answer from what you know ",
                 "or would expect about it.\n\n")
  keys <- json_keys(p, "{\"answer\": \"yes|no\", \"probability\": 0-100}")
  if (wording == "contains") {
    paste0(head, "Does it deal with each of the following issues?\n", topic_list(p), "\n\n",
           "For each issue answer \"yes\" or \"no\", and give the probability (0-100) that it deals with it.\n",
           "Respond with JSON only: ", keys)
  } else {
    paste0(head, "Is each of the following issues missing from it?\n", topic_list(p), "\n\n",
           "For each issue answer \"yes\" if it does not deal with it, or \"no\" if it does, ",
           "and give the probability (0-100) that it is missing.\nRespond with JSON only: ", keys)
  }
}

prompt_read <- function(text, wording, p, doc_type, evidence) {
  head <- paste0("Below is the text of ", doc_type, ".\n\n<text>\n", text, "\n</text>\n\n")
  keys <- json_keys(p, if (evidence) "{\"answer\": \"yes|no\", \"evidence\": \"...\"}" else "{\"answer\": \"yes|no\"}")
  ev <- if (!evidence) "" else if (wording == "contains") {
    "If yes, quote the passage (at most two sentences) as evidence; if no, leave evidence empty.\n"
  } else {
    "If no, quote the passage (at most two sentences) as evidence; if yes, leave evidence empty.\n"
  }
  if (wording == "contains") {
    paste0(head, "Based only on this text: does it deal with each of the following issues?\n", topic_list(p),
           "\n\nFor each issue answer \"yes\" or \"no\".\n", ev, "Respond with JSON only: ", keys)
  } else {
    paste0(head, "Based only on this text: is each of the following issues missing from it?\n", topic_list(p),
           "\n\nFor each issue answer \"yes\" if the text does not deal with it, or \"no\" if it does.\n",
           ev, "Respond with JSON only: ", keys)
  }
}

#' How big is a run? Calls, tokens and cost before sending anything
#'
#' Token counts are estimated at about four characters per token, which is close for English
#' legal text and most current tokenisers. Use it to choose between whole texts and excerpts, and
#' to set the context window of local models (the longest prompt must fit).
#'
#' @param items Output of [expectation_items()] and/or [reading_items()].
#' @param models Number of models (or a list of models).
#' @param out_tokens Expected output tokens per call (about 15 per provision without evidence).
#' @param price_in,price_out Optional prices in US dollars per million input and output tokens.
#' @return A one-row tibble: `calls`, `tokens_in`, `tokens_out`, `longest_prompt_tokens` and
#'   `cost` (`NA` without prices).
#' @examples
#' items <- expectation_items(toy_agreements, desta_core)
#' estimate_load(items, models = 3, price_in = 3, price_out = 15)
#' @export
estimate_load <- function(items, models = 1, out_tokens = 150, price_in = NA, price_out = NA) {
  check_df(items, "prompt", "items", unique_id = FALSE)
  if (is.list(models)) models <- length(if (inherits(models, "absentia_model")) list(models) else models)
  tin <- sum(nchar(items$prompt)) / 4 * models
  tout <- nrow(items) * out_tokens * models
  tibble::tibble(calls = nrow(items) * models, tokens_in = round(tin), tokens_out = round(tout),
                 longest_prompt_tokens = round(max(nchar(items$prompt)) / 4),
                 cost = (tin * price_in + tout * price_out) / 1e6)
}
