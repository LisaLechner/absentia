#' Questions without the text: what does the model expect?
#'
#' To learn what a model assumes about your documents, ask it about each document without showing
#' the text, only a short description such as "the constitution of Portugal, adopted in 1976". Its
#' answers show which categories it expects, and how strongly, before it reads anything.
#'
#' Each question asks about all categories at once, for a yes or no and a probability from 0 to
#' 100. This keeps the number of calls small: 25 documents, two wordings and two repetitions make
#' 100 short calls.
#'
#' @param documents A data frame with a unique `id` and a `description` of each document. Name the
#'   document as you would to a colleague. To see what the model expects of documents of this
#'   kind in general, add a row with a generic description such as `"a national constitution"`.
#' @param categories Output of [categories()].
#' @param wordings `"contains"` asks whether the document contains each category, `"lacks"`
#'   whether it lacks it. Asking both ways shows whether a model simply agrees with the question.
#' @param repetitions How often to ask each question. Answers vary between calls; two repetitions
#'   are enough for a first look.
#' @return A tibble with one row per question: `question_id`, `doc`, `version` (`NA`),
#'   `condition` (`"without_text"`), `wording`, `repetition`, `n_chars` and `prompt`.
#' @seealso [questions_with_text()] for the questions with the text, [estimate_cost()] for the
#'   size of a run.
#' @examples
#' questions <- questions_without_text(toy_constitutions, constitution_rights, repetitions = 1)
#' nrow(questions)
#' cat(questions$prompt[1])
#' @export
questions_without_text <- function(documents, categories, wordings = c("contains", "lacks"),
                                   repetitions = 2) {
  categories <- as_categories(categories)
  check_table(documents, c("id", "description"), "documents", unique_id = TRUE)
  wordings <- check_wordings(wordings)
  check_whole_number(repetitions, "repetitions")

  grid <- tidyr::expand_grid(
    row = seq_len(nrow(documents)), wording = wordings, repetition = seq_len(repetitions)
  )
  doc <- as.character(documents$id[grid$row])
  prompt <- mapply(
    prompt_without_text, documents$description[grid$row], grid$wording,
    MoreArgs = list(categories = categories), USE.NAMES = FALSE
  )
  tibble::tibble(
    question_id = paste(doc, "without_text", grid$wording, grid$repetition, sep = "|"),
    doc = doc,
    version = NA_character_,
    condition = "without_text",
    wording = grid$wording,
    repetition = as.integer(grid$repetition),
    n_chars = nchar(prompt),
    prompt = prompt
  )
}

#' Questions with the text: what does the model report?
#'
#' Asks the model, for each document, which categories the text contains. Use it with the output
#' of [make_removal_test()], which adds edited copies in which one category has been removed. All
#' categories are asked at once, so the question does not reveal which one was removed.
#'
#' @param documents A data frame with `id` and `text`, usually the output of
#'   [make_removal_test()] (its `version` column is kept).
#' @param categories Output of [categories()].
#' @param document_type What the documents are, as it reads after "Below is the text of", e.g.
#'   `"a national constitution"`.
#' @param wordings See [questions_without_text()].
#' @param evidence Ask the model to quote the passage behind each yes. This costs more output
#'   tokens, but makes errors easy to check by reading.
#' @return A tibble with one row per question: `question_id`, `doc`, `version`, `condition`
#'   (`"with_text"`), `wording`, `repetition`, `n_chars` and `prompt`.
#' @examples
#' test <- make_removal_test(toy_constitutions[1:2, ], constitution_rights)
#' questions <- questions_with_text(test, constitution_rights, "a national constitution")
#' table(questions$version)
#' @export
questions_with_text <- function(documents, categories, document_type,
                                wordings = c("contains", "lacks"), evidence = FALSE) {
  categories <- as_categories(categories)
  check_table(documents, c("id", "text"), "documents")
  check_string(document_type, "document_type")
  wordings <- check_wordings(wordings)
  version <- if ("version" %in% names(documents)) as.character(documents$version) else rep("original", nrow(documents))
  if (anyDuplicated(paste(documents$id, version))) {
    cli::cli_abort("Each document ({.field id} and {.field version}) may appear only once.")
  }

  grid <- tidyr::expand_grid(row = seq_len(nrow(documents)), wording = wordings)
  doc <- as.character(documents$id[grid$row])
  prompt <- mapply(
    prompt_with_text, documents$text[grid$row], grid$wording,
    MoreArgs = list(categories = categories, document_type = document_type, evidence = evidence),
    USE.NAMES = FALSE
  )
  tibble::tibble(
    question_id = paste(doc, version[grid$row], "with_text", grid$wording, sep = "|"),
    doc = doc,
    version = version[grid$row],
    condition = "with_text",
    wording = grid$wording,
    repetition = 1L,
    n_chars = nchar(prompt),
    prompt = prompt
  )
}

#' How big is a run? Calls, tokens and cost before you start
#'
#' Run this before [ask_models()] to see what a test will take, to choose between whole texts and
#' excerpts, and to set the context window of local models: the longest prompt must fit. Tokens
#' are estimated at four characters each, which is close for English text.
#'
#' @param questions Output of [questions_without_text()] and/or [questions_with_text()].
#' @param models A model, a list of models, or the number of models.
#' @param output_tokens Expected answer length in tokens per call (about 15 per category without
#'   evidence).
#' @param price_input,price_output Optional prices in US dollars per million input and output
#'   tokens, as listed by the provider.
#' @return A one-row tibble: `calls`, `input_tokens`, `output_tokens`, `longest_prompt_tokens`
#'   and `cost_usd` (`NA` without prices).
#' @examples
#' questions <- questions_without_text(toy_constitutions, constitution_rights)
#' estimate_cost(questions, models = 3, price_input = 3, price_output = 15)
#' @export
estimate_cost <- function(questions, models = 1, output_tokens = 150, price_input = NA,
                          price_output = NA) {
  check_table(questions, "prompt", "questions")
  n_models <- count_models(models)
  input_tokens <- sum(nchar(questions$prompt)) / 4 * n_models
  output_total <- nrow(questions) * output_tokens * n_models
  tibble::tibble(
    calls = nrow(questions) * n_models,
    input_tokens = round(input_tokens),
    output_tokens = round(output_total),
    longest_prompt_tokens = round(max(nchar(questions$prompt)) / 4),
    cost_usd = (input_tokens * price_input + output_total * price_output) / 1e6
  )
}

count_models <- function(models) {
  if (inherits(models, "absentia_model")) {
    return(1L)
  }
  n <- if (is.list(models)) length(models) else models
  check_whole_number(n, "models")
  n
}

# ---- The prompts --------------------------------------------------------------------------------
# Both wordings ask about every category in one call and request JSON with one entry per category.

category_list <- function(categories) {
  paste0("- ", categories$name, ": ", categories$definition, collapse = "\n")
}

json_template <- function(categories, value) {
  paste0("{", paste0("\"", categories$name, "\": ", value, collapse = ", "), "}")
}

prompt_without_text <- function(description, wording, categories) {
  intro <- paste0(
    "Consider ", description, ". You are not given its text: ",
    "answer from what you know or would expect about it.\n\n"
  )
  template <- json_template(categories, "{\"answer\": \"yes|no\", \"probability\": 0-100}")
  if (wording == "contains") {
    paste0(
      intro, "Does it deal with each of the following?\n", category_list(categories), "\n\n",
      "For each, answer \"yes\" or \"no\", ",
      "and give the probability (0-100) that it deals with it.\n",
      "Respond with JSON only: ", template
    )
  } else {
    paste0(
      intro, "Is each of the following missing from it?\n", category_list(categories), "\n\n",
      "For each, answer \"yes\" if it does not deal with it, or \"no\" if it does, ",
      "and give the probability (0-100) that it is missing.\n",
      "Respond with JSON only: ", template
    )
  }
}

prompt_with_text <- function(text, wording, categories, document_type, evidence) {
  intro <- paste0("Below is the text of ", document_type, ".\n\n<text>\n", text, "\n</text>\n\n")
  answer_format <- if (evidence) {
    "{\"answer\": \"yes|no\", \"evidence\": \"...\"}"
  } else {
    "{\"answer\": \"yes|no\"}"
  }
  template <- json_template(categories, answer_format)
  ask_evidence <- ""
  if (evidence) {
    ask_evidence <- paste0(
      "If ", if (wording == "contains") "yes" else "no",
      ", quote the passage (at most two sentences) as evidence; otherwise leave evidence empty.\n"
    )
  }
  if (wording == "contains") {
    paste0(
      intro, "Based only on this text: does it deal with each of the following?\n",
      category_list(categories), "\n\n",
      "For each, answer \"yes\" or \"no\".\n",
      ask_evidence, "Respond with JSON only: ", template
    )
  } else {
    paste0(
      intro, "Based only on this text: is each of the following missing from it?\n",
      category_list(categories), "\n\n",
      "For each, answer \"yes\" if the text does not deal with it, or \"no\" if it does.\n",
      ask_evidence, "Respond with JSON only: ", template
    )
  }
}
