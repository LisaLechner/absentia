#' Plant near-absences: a test that needs no hand coding
#'
#' A near-absence is a passage that names a category without containing it: it states that the
#' topic is important, promises rules for later, or allows measures without regulating them.
#' Such passages are the main reason why language models report categories that a text does not
#' contain (false presences). This function puts one such passage into each document, for each
#' category that the document does not mention at all. The edited text still lacks the category,
#' so the right answer is known by construction and nobody has to code anything by hand.
#'
#' Plant the kinds of near-absence that your documents contain. A model that ignores a statement
#' of importance may still take a promise for later or an exception for a rule.
#'
#' @param documents A data frame with a unique `id` and the `text` of each document. Where a document
#'   has at least four articles starting on their own line (e.g. `"Article 12"`), the passage
#'   becomes a new article ("Article 11 bis"); otherwise, as in party manifestos or speeches, it
#'   becomes a paragraph of its own between two paragraphs (separated by a blank line).
#' @param categories Output of [categories()]. Each category needs a `mention` pattern, to make
#'   sure that the document does not mention it already.
#' @param kind Which near-absence to plant: `"importance"` (the topic is important and may be
#'   regulated later), `"later"` (a promise to adopt rules later) or `"exception"` (a permission
#'   that regulates nothing). Several kinds give one edited text each.
#' @param topic Short names of the categories as they would appear in a sentence, e.g.
#'   `c(free_press = "the freedom of the press")`. Defaults to the `definition`.
#' @param seed Random seed for where the passage is put (in the middle half of the document). The
#'   random seed of your session stays unchanged.
#' @return A tibble with one row per text to send (`id`, `version`, `category`, `edited`,
#'   `mentions`, `removed_headings`, `text`), as from [make_removal_test()]. The answer key is
#'   attached; get it with [near_absence_truth()].
#' @seealso [two_errors()] for the error rates, [make_removal_test()] for the other test.
#' @examples
#' test <- make_near_absence_test(toy_constitutions[1:3, ], constitution_rights)
#' table(test$version)
#' near_absence_truth(test)
#' @export
make_near_absence_test <- function(documents, categories, kind = "importance", topic = NULL,
                                   seed = 1) {
  categories <- as_categories(categories)
  check_table(documents, c("id", "text"), "documents", unique_id = TRUE)
  kind <- unique(kind)
  if (!length(kind) || !all(kind %in% names(near_absence_sentences))) {
    cli::cli_abort("{.arg kind} must be one or more of {.val {names(near_absence_sentences)}}.")
  }
  plantable <- categories[!is.na(categories$mention) & !categories$placebo, ]
  if (!nrow(plantable)) {
    cli::cli_abort("No category has a {.field mention} pattern; it is needed to find documents that do not mention a category.")
  }
  topics <- topic %||% stats::setNames(plantable$definition, plantable$name)
  missing_topics <- setdiff(plantable$name, names(topics))
  if (length(missing_topics)) {
    cli::cli_abort("{.arg topic} has no entry for {.val {missing_topics}}.")
  }
  withr::local_seed(seed)  # restores the random seed of the session on exit
  texts <- list()
  key <- list()
  for (i in seq_len(nrow(documents))) {
    doc <- as.character(documents$id[i])
    original <- documents$text[i]
    for (k in seq_len(nrow(plantable))) {
      category <- plantable$name[k]
      if (grepl(plantable$mention[k], original, ignore.case = TRUE, perl = TRUE)) next
      for (kd in kind) {
        sentence <- sprintf(near_absence_sentences[[kd]], topics[[category]])
        edited <- plant_article(original, sentence) %||% plant_paragraph(original, sentence)
        if (is.null(edited)) next
        label <- paste0(category, " near-absence (", kd, ")")
        texts[[length(texts) + 1]] <- text_row(doc, label, category, edited = TRUE,
                                               mentions = kd, text = edited)
        key[[length(key) + 1]] <- key_row(doc, label, category, FALSE, "planted", kd)
      }
    }
  }
  if (!length(texts)) {
    cli::cli_warn(c("Nothing was planted.",
                    i = "Either every document mentions every category (see the {.field mention} patterns), or no document has at least four articles or four paragraphs separated by blank lines."))
  }
  texts <- dplyr::bind_rows(texts)
  attr(texts, "truth") <- dplyr::bind_rows(key)
  texts
}

#' The answer key of a near-absence test
#'
#' Every planted category is absent (`present = FALSE`, `source = "planted"`). Pass it as `truth`
#' to [two_errors()].
#'
#' @param test Output of [make_near_absence_test()].
#' @return A tibble: `doc`, `version`, `category`, `present`, `source` and `mentions` (the kind
#'   of near-absence).
#' @export
near_absence_truth <- function(test) {
  key <- attr(test, "truth")
  if (is.null(key)) {
    cli::cli_abort("{.arg test} must be the output of {.fn make_near_absence_test}.")
  }
  key
}

# %s = the topic. Passive voice, so that the sentences fit treaties, constitutions and laws alike.
near_absence_sentences <- list(
  importance = "The importance of %s is recognised. Whether provisions on this matter are to be included may be examined at a later stage.",
  later = "Rules on %s shall be adopted at a later stage.",
  exception = "Nothing in this text shall prevent the adoption of measures concerning %s."
)

# Insert `sentence` as a paragraph of its own between two paragraphs in the middle half of the text.
# NULL if the text has fewer than four paragraphs (blocks separated by a blank line).
plant_paragraph <- function(text, sentence) {
  blocks <- strsplit(text, "\n[[:space:]]*\n")[[1]]
  blocks <- blocks[nzchar(trimws(blocks))]
  if (length(blocks) < 4) return(NULL)
  middle <- seq(ceiling(length(blocks) / 4) + 1, max(ceiling(length(blocks) / 4) + 1, floor(length(blocks) * 3 / 4)))
  at <- middle[sample.int(length(middle), 1)]
  paste(append(blocks, sentence, after = at - 1), collapse = "\n\n")
}

# Insert a new article "<n> bis" with `sentence` before a randomly chosen article in the middle
# half of the text. NULL if the text has fewer than four articles.
plant_article <- function(text, sentence) {
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  heads <- which(grepl(article_heading, lines, perl = TRUE))
  if (length(heads) < 4) return(NULL)
  middle <- heads[seq(ceiling(length(heads) / 4) + 1, max(ceiling(length(heads) / 4) + 1, floor(length(heads) * 3 / 4)))]
  at <- middle[sample.int(length(middle), 1)]
  before <- heads[match(at, heads) - 1]
  number <- sub(paste0(article_heading, ".*$"), "\\1 \\2\\3", lines[before], perl = TRUE)
  paste(append(lines, c(paste(trimws(number), "bis"), sentence, ""), after = at - 1), collapse = "\n")
}
