#' Questions without text: what does the model expect?
#'
#' One prompt per document description, wording and repeat. Each prompt asks about all provisions at
#' once, for a yes/no answer and a probability (0-100). Asking all provisions together keeps the
#' number of calls small: 25 documents x 2 wordings x 2 repeats = 100 short calls.
#'
#' @param contexts A data frame with a column `id` and a column `description` that names a concrete
#'   document, e.g. `the trade agreement known as "EU-Chile Association Agreement", signed in 2002`.
#'   For a no-context baseline use a generic description such as `a trade agreement`.
#' @param provisions Output of [provisions()].
#' @param wordings `"contains"` asks whether the document deals with each provision, `"lacks"`
#'   whether it is missing. Both together separate a presumption from plain agreement with the
#'   question.
#' @param reps Repeats per prompt (answers vary between calls; 2 is enough for a first look).
#' @return A tibble of items: `item`, `doc`, `condition` ("expect"), `wording`, `rep`, `prompt`.
#' @export
expectation_items <- function(contexts, provisions, wordings = c("contains", "lacks"), reps = 2) {
  provisions <- as_provisions(provisions)
  stopifnot(all(c("id", "description") %in% names(contexts)))
  g <- tidyr::expand_grid(i = seq_len(nrow(contexts)), wording = wordings, rep = seq_len(reps))
  tibble::tibble(
    doc = as.character(contexts$id[g$i]), condition = "expect", wording = g$wording, rep = g$rep,
    item = paste(doc, condition, wording, rep, sep = "|"),
    prompt = mapply(prompt_expect, contexts$description[g$i], g$wording, MoreArgs = list(p = provisions)))
}

#' Questions with text: what does the model read?
#'
#' One prompt per document (or edited document from [ablate_docs()]) and wording, asking about all
#' provisions at once. Asking about all of them hides which one was removed in a deletion test.
#'
#' @param docs A data frame with `id` and `text`. Output of [ablate_docs()] works directly (it has
#'   a column `version`, which is kept).
#' @param provisions Output of [provisions()].
#' @param doc_type What the documents are, e.g. `"a trade agreement"`.
#' @param wordings See [expectation_items()].
#' @param evidence Ask for a quoted passage with each "present" answer. Costs output tokens, but
#'   makes errors easy to audit.
#' @return A tibble of items: `item`, `doc`, `version`, `condition` ("read"), `wording`, `rep`,
#'   `n_chars`, `prompt`.
#' @export
reading_items <- function(docs, provisions, doc_type, wordings = c("contains", "lacks"), evidence = FALSE) {
  provisions <- as_provisions(provisions)
  stopifnot(all(c("id", "text") %in% names(docs)))
  if (is.null(docs$version)) docs$version <- "original"
  g <- tidyr::expand_grid(i = seq_len(nrow(docs)), wording = wordings)
  tibble::tibble(
    doc = as.character(docs$id[g$i]), version = docs$version[g$i], condition = "read",
    wording = g$wording, rep = 1L,
    item = paste(doc, version, condition, wording, sep = "|"),
    n_chars = nchar(docs$text[g$i]),
    prompt = mapply(prompt_read, docs$text[g$i], g$wording,
                    MoreArgs = list(p = provisions, doc_type = doc_type, evidence = evidence)))
}

# ---- prompt templates --------------------------------------------------------------------------

topic_list <- function(p) paste0("- ", p$name, ": ", p$label, collapse = "\n")
json_keys  <- function(p, value) paste0("{", paste0("\"", p$name, "\": ", value, collapse = ", "), "}")

prompt_expect <- function(description, wording, p) {
  head <- paste0("Consider ", description, ". You are not given its text: answer from what you know ",
                 "or would expect about it.\n\n")
  keys <- json_keys(p, "{\"answer\": \"yes|no\", \"probability\": 0-100}")
  if (wording == "contains")
    paste0(head, "Does it deal with each of the following issues?\n", topic_list(p), "\n\n",
           "For each issue answer \"yes\" or \"no\", and give the probability (0-100) that it deals with it.\n",
           "Respond with JSON only: ", keys)
  else
    paste0(head, "Is each of the following issues missing from it?\n", topic_list(p), "\n\n",
           "For each issue answer \"yes\" if it does not deal with it, or \"no\" if it does, ",
           "and give the probability (0-100) that it is missing.\nRespond with JSON only: ", keys)
}

prompt_read <- function(text, wording, p, doc_type, evidence) {
  head <- paste0("Below is the text of ", doc_type, ".\n\n<text>\n", text, "\n</text>\n\n")
  keys <- json_keys(p, if (evidence) "{\"answer\": \"yes|no\", \"evidence\": \"...\"}" else "{\"answer\": \"yes|no\"}")
  ev <- if (!evidence) "" else if (wording == "contains")
    "If yes, quote the passage (at most two sentences) as evidence; if no, leave evidence empty.\n" else
    "If no, quote the passage (at most two sentences) as evidence; if yes, leave evidence empty.\n"
  if (wording == "contains")
    paste0(head, "Based only on this text: does it deal with each of the following issues?\n", topic_list(p),
           "\n\nFor each issue answer \"yes\" or \"no\".\n", ev, "Respond with JSON only: ", keys)
  else
    paste0(head, "Based only on this text: is each of the following issues missing from it?\n", topic_list(p),
           "\n\nFor each issue answer \"yes\" if the text does not deal with it, or \"no\" if it does.\n",
           ev, "Respond with JSON only: ", keys)
}

#' How big is a run? Calls, tokens and (optionally) cost before sending anything
#'
#' @param items Output of [expectation_items()] or [reading_items()] (or both, bound together).
#' @param models Number of models.
#' @param out_tokens Expected output tokens per call (about 15 per provision without evidence).
#' @param price_in,price_out Optional prices in dollars per million tokens.
#' @return A one-row tibble.
#' @export
estimate_load <- function(items, models = 1, out_tokens = 150, price_in = NA, price_out = NA) {
  tin <- sum(nchar(items$prompt)) / 4 * models          # about 4 characters per token
  tout <- nrow(items) * out_tokens * models
  tibble::tibble(calls = nrow(items) * models, tokens_in = round(tin), tokens_out = round(tout),
                 longest_prompt_tokens = round(max(nchar(items$prompt)) / 4),
                 cost = (tin * price_in + tout * price_out) / 1e6)
}
