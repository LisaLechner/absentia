#' Remove one category from a text
#'
#' The removal test needs documents in which a category is certainly absent. Instead of searching
#' for such documents and coding them by hand, `remove_category()` takes a document that contains
#' the category and deletes the article (or chapter) on it. The remaining articles and the
#' references to them are renumbered, so the gap does not give the deletion away, and sentences
#' that referred to a removed article are dropped.
#'
#' With `mentions = "remove"`, every sentence that names the category is dropped as well.
#' Comparing both versions separates two reasons why a model might still report the category:
#' "documents like this contain it" (an expectation) and "the text names it somewhere" (a
#' mention).
#'
#' The edit is mechanical. Read [check_removals()] before you send edited texts to a model.
#'
#' @param text One document as a single string. Articles must start on their own line, e.g.
#'   "Article 12" (or "ARTICLE 12", "Art. 12"); chapters likewise with "Chapter 3".
#' @param heading Regular expression matched, ignoring case, against each heading line together
#'   with the line after it, where many documents put the title.
#' @param unit `"article"` or `"chapter"`: what to remove.
#' @param mentions `"keep"` or `"remove"` (see above).
#' @param mention Regular expression for mentions; defaults to `heading`.
#' @return A list: `text` (the edited text), `changed` (`FALSE` if no heading matched and the text
#'   is unchanged), `removed_headings`, `mentions_removed` (whether any mention was dropped) and
#'   `position` (where the removed text began, in characters).
#' @section Limits: Only article numbers written as whole numbers are renumbered ("Article 12",
#'   not "Article 12.3" or "Article XII"); in a list such as "Articles 3 and 4", only the first
#'   number is updated.
#' @seealso [make_removal_test()] for many documents and categories at once.
#' @examples
#' edit <- remove_category(toy_constitutions$text[1], "expression|speech")
#' edit$removed_headings
#' cat(edit$text)
#' @export
remove_category <- function(text, heading, unit = c("article", "chapter"),
                            mentions = c("keep", "remove"), mention = heading) {
  check_string(text, "text")
  check_string(heading, "heading")
  unit <- match.arg(unit)
  mentions <- match.arg(mentions)
  unchanged <- list(
    text = text, changed = FALSE, removed_headings = character(), mentions_removed = FALSE,
    position = NA_integer_
  )

  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  units <- find_units(lines, unit)
  hit <- grepl(heading, units$titles, ignore.case = TRUE, perl = TRUE)
  if (!any(hit)) {
    return(unchanged)
  }

  dropped <- units$unit_of_line %in% which(hit)
  position <- sum(nchar(lines[seq_len(which(dropped)[1] - 1)]) + 1)
  numbers_before <- article_numbers(lines)
  numbers_removed <- article_numbers(lines[dropped])
  kept <- lines[!dropped]
  if (unit == "chapter") {
    kept <- renumber_chapters(kept)
  }
  body <- paste(kept, collapse = "\n")

  if (length(numbers_removed)) {
    body <- drop_sentences(body, reference_pattern(numbers_removed))
  }
  mentions_removed <- FALSE
  if (mentions == "remove" && !is.na(mention)) {
    shorter <- drop_sentences(body, mention)
    mentions_removed <- nchar(shorter) < nchar(body)
    body <- shorter
  }
  kept_numbers <- setdiff(numbers_before, numbers_removed)
  new_numbers <- stats::setNames(as.character(seq_along(kept_numbers)), kept_numbers)
  body <- renumber_articles(body, new_numbers)

  list(
    text = body,
    changed = TRUE,
    removed_headings = trimws(gsub("\\s+", " ", units$titles[hit])),
    mentions_removed = mentions_removed,
    position = position
  )
}

#' Build a removal test from your documents
#'
#' For each document and each category with a `heading` pattern, makes an edited copy without that
#' category (see [remove_category()]). In the copy, the category is absent by construction; in
#' the unedited document it is present, because its article was found. You get documents with a
#' known answer without coding anything by hand. Pass the result to [questions_with_text()], and
#' its answer key, [removal_truth()], to [test_removals()].
#'
#' @param documents A data frame with a unique `id` and the `text` of each document.
#' @param categories Output of [categories()]; categories without a `heading` are skipped.
#' @param unit `"article"` or `"chapter"`; see [remove_category()].
#' @param mentions `"keep"`, `"remove"`, or both (`c("keep", "remove")`) to build both versions.
#' @param excerpt `NA` to send whole texts, or a number of characters. With a number, the model
#'   sees an excerpt: the beginning of the document and the stretch where the removed article
#'   was. Each edited excerpt gets an unedited excerpt of the same place, so the two differ only
#'   by the removed article. Excerpts are much cheaper, but also easier to read than whole texts,
#'   so the errors you measure are a lower bound.
#' @return A tibble with one row per text to send: `id`, `version` (a label such as
#'   `"original"` or `"free_press removed"`), `category` (the category the edit concerns),
#'   `edited`, `mentions` (`"kept"` or `"removed"`), `removed_headings` and `text`. The answer key
#'   is attached; get it with [removal_truth()].
#' @examples
#' test <- make_removal_test(toy_constitutions, constitution_rights)
#' table(test$version)
#' head(removal_truth(test))
#' @export
make_removal_test <- function(documents, categories, unit = "article", mentions = "keep",
                              excerpt = NA) {
  categories <- as_categories(categories)
  check_table(documents, c("id", "text"), "documents", unique_id = TRUE)
  if (!length(mentions) || !all(mentions %in% c("keep", "remove"))) {
    cli::cli_abort("{.arg mentions} must be {.val keep}, {.val remove} or both.")
  }
  if (!is.na(excerpt) && (!is.numeric(excerpt) || excerpt < 200)) {
    cli::cli_abort("{.arg excerpt} must be {.code NA} or a number of characters (at least 200).")
  }
  removable <- categories[!is.na(categories$heading), ]
  if (!nrow(removable)) {
    cli::cli_abort("No category has a {.field heading} pattern, so there is nothing to remove.")
  }

  parts <- lapply(seq_len(nrow(documents)), function(i) {
    removal_test_for_document(
      as.character(documents$id[i]), documents$text[i], removable, unit, mentions, excerpt
    )
  })
  texts <- dplyr::bind_rows(lapply(parts, `[[`, "texts"))
  key <- dplyr::bind_rows(lapply(parts, `[[`, "key"))
  if (!any(key$source == "removed")) {
    cli::cli_warn(c(
      "No heading pattern matched in any document, so nothing was removed.",
      i = "Check the {.field heading} patterns and {.arg unit}."
    ))
  }
  attr(texts, "truth") <- key
  texts
}

#' The answer key of a removal test
#'
#' Lists, for every text in a removal test, whether each tested category is present. Pass it as
#' `truth` to [test_removals()] and, for the share of documents with each category, to
#' [compare_expectations()].
#'
#' The `source` column says how each answer is known: `"removed"` (absent because its article was
#' deleted), `"heading found"` (present, because an article with a matching heading exists) or
#' `"no heading"` (absent from the unedited document because no heading matched). The last is a
#' coding by headings, and can be wrong if a category sits in an article with another title.
#' [test_removals()] therefore uses only the first two by default.
#'
#' @param test Output of [make_removal_test()].
#' @return A tibble: `doc`, `version`, `category`, `present`, `source` and `mentions`.
#' @examples
#' removal_truth(make_removal_test(toy_constitutions[1, ], constitution_rights))
#' @export
removal_truth <- function(test) {
  key <- attr(test, "truth")
  if (is.null(key)) {
    cli::cli_abort("{.arg test} must be the output of {.fn make_removal_test}.")
  }
  key
}

#' Check the edits before you use them
#'
#' One row per edited text: which headings were removed, how long the text is, and whether the
#' category is still named somewhere else. Read the `removed_headings` column: a pattern that
#' matches the wrong article is the most common mistake. Where `still_mentioned` is `TRUE`, the
#' category may still be covered elsewhere in the text, which would make the removal incomplete.
#'
#' @param test Output of [make_removal_test()].
#' @param documents The original documents (`id`, `text`).
#' @param categories Output of [categories()], to look for remaining mentions.
#' @return A tibble: `doc`, `category`, `mentions`, `removed_headings`, `still_mentioned`,
#'   `chars_sent` and `chars_original`.
#' @examples
#' test <- make_removal_test(toy_constitutions, constitution_rights)
#' check_removals(test, toy_constitutions, constitution_rights)
#' @export
check_removals <- function(test, documents, categories) {
  categories <- as_categories(categories)
  check_table(test, c("id", "version", "category", "edited", "text"), "test")
  check_table(documents, c("id", "text"), "documents", unique_id = TRUE)
  edited <- test[test$edited, ]
  mention_of <- stats::setNames(categories$mention, categories$name)
  still_mentioned <- mapply(function(text, category) {
    pattern <- mention_of[[category]]
    !is.na(pattern) && grepl(pattern, text, ignore.case = TRUE, perl = TRUE)
  }, edited$text, edited$category, USE.NAMES = FALSE)
  original_chars <- stats::setNames(nchar(documents$text), as.character(documents$id))
  tibble::tibble(
    doc = edited$id,
    category = edited$category,
    mentions = edited$mentions,
    removed_headings = edited$removed_headings,
    still_mentioned = still_mentioned,
    chars_sent = nchar(edited$text),
    chars_original = unname(original_chars[edited$id])
  )
}

# ---- Building the test, one document at a time -------------------------------------------------

# Returns list(texts = <texts to send>, key = <answer key>) for one document.
removal_test_for_document <- function(doc, original, removable, unit, mentions, excerpt) {
  texts <- list()
  key <- list()
  for (k in seq_len(nrow(removable))) {
    category <- removable$name[k]
    edits <- lapply(mentions, function(m) {
      remove_category(original, removable$heading[k], unit = unit, mentions = m,
                      mention = removable$mention[k])
    })
    if (!edits[[1]]$changed) {
      # No heading for this category: absent from the unedited document, judged by its headings.
      key[[length(key) + 1]] <- key_row(doc, "original", category, FALSE, "no heading")
      next
    }
    for (j in seq_along(mentions)) {
      label <- removal_label(category, mentions[j], several = length(mentions) > 1)
      edit <- edits[[j]]
      texts[[length(texts) + 1]] <- text_row(
        doc, label, category, edited = TRUE, mentions = mention_label(mentions[j]),
        removed_headings = edit$removed_headings,
        text = cut_excerpt(edit$text, excerpt, edit$position)
      )
      key[[length(key) + 1]] <- key_row(doc, label, category, FALSE, "removed",
                                        mention_label(mentions[j]))
    }
    if (is.na(excerpt)) {
      key[[length(key) + 1]] <- key_row(doc, "original", category, TRUE, "heading found")
    } else {
      label <- paste(category, "excerpt")
      texts[[length(texts) + 1]] <- text_row(
        doc, label, category, edited = FALSE,
        text = cut_excerpt(original, excerpt, edits[[1]]$position)
      )
      key[[length(key) + 1]] <- key_row(doc, label, category, TRUE, "heading found")
    }
  }
  if (is.na(excerpt)) {
    texts[[length(texts) + 1]] <- text_row(doc, "original", NA_character_, edited = FALSE,
                                           text = original)
  }
  list(texts = dplyr::bind_rows(texts), key = dplyr::bind_rows(key))
}

removal_label <- function(category, mentions, several) {
  label <- paste(category, "removed")
  if (several) label <- paste0(label, ", mentions ", mention_label(mentions))
  label
}

mention_label <- function(mentions) if (mentions == "keep") "kept" else "removed"

text_row <- function(doc, version, category, edited, mentions = NA_character_,
                     removed_headings = character(), text) {
  tibble::tibble(
    id = doc, version = version, category = category, edited = edited, mentions = mentions,
    removed_headings = paste(removed_headings, collapse = " | "), text = text
  )
}

key_row <- function(doc, version, category, present, source, mentions = NA_character_) {
  tibble::tibble(
    doc = doc, version = version, category = category, present = present, source = source,
    mentions = mentions
  )
}

# ---- Editing a text ------------------------------------------------------------------------------

article_heading <- "^\\s*(ARTICLE|Article|Art\\.)\\s+([0-9]+)([A-Za-z]?)\\b"
chapter_heading <- "^\\s*(CHAPTER|Chapter)\\s+([0-9]+|[IVXLC]+)\\b"

# Which unit (article or chapter) each line belongs to (0 = before the first heading), and the
# title of each unit: its heading line plus the next line.
find_units <- function(lines, unit) {
  is_heading <- grepl(if (unit == "article") article_heading else chapter_heading, lines,
                      perl = TRUE)
  titles <- vapply(which(is_heading), function(i) {
    paste(lines[i], if (i < length(lines)) lines[i + 1] else "")
  }, "")
  list(unit_of_line = cumsum(is_heading), titles = titles)
}

article_numbers <- function(lines) {
  headings <- lines[grepl(article_heading, lines, perl = TRUE)]
  unique(sub(paste0(article_heading, ".*$"), "\\2", headings, perl = TRUE))
}

# A pattern for sentences that refer to any of the given article numbers.
reference_pattern <- function(numbers) {
  paste0("\\b(Articles?|Art\\.)\\s+(", paste(numbers, collapse = "|"), ")\\b(?![.][0-9])")
}

# Replace article numbers in headings and references, following `map` (old -> new number).
renumber_articles <- function(text, map) {
  reference <- "\\b(Articles?|ARTICLE|Art\\.)(\\s+)([0-9]+)\\b(?![.][0-9])"
  hits <- gregexpr(reference, text, perl = TRUE)
  regmatches(text, hits) <- lapply(regmatches(text, hits), function(found) {
    old <- sub(reference, "\\3", found, perl = TRUE)
    new <- ifelse(old %in% names(map), map[old], old)
    paste0(sub(reference, "\\1\\2", found, perl = TRUE), new)
  })
  text
}

# Number chapters 1, 2, 3, ... again (Arabic numbers only).
renumber_chapters <- function(lines) {
  chapter <- "^(\\s*(?:CHAPTER|Chapter)\\s+)([0-9]+)\\b"
  is_chapter <- grepl(chapter, lines, perl = TRUE)
  lines[is_chapter] <- mapply(function(line, n) sub(chapter, paste0("\\1", n), line, perl = TRUE),
                              lines[is_chapter], seq_len(sum(is_chapter)), USE.NAMES = FALSE)
  lines
}

# Drop every sentence that matches `pattern`, paragraph by paragraph.
drop_sentences <- function(text, pattern) {
  paragraphs <- strsplit(text, "\n", fixed = TRUE)[[1]]
  kept <- vapply(paragraphs, function(paragraph) {
    if (!grepl(pattern, paragraph, ignore.case = TRUE, perl = TRUE)) {
      return(paragraph)
    }
    sentences <- unlist(strsplit(paragraph, "(?<=[.;:])\\s+(?=[A-Z(])", perl = TRUE))
    paste(sentences[!grepl(pattern, sentences, ignore.case = TRUE, perl = TRUE)], collapse = " ")
  }, "", USE.NAMES = FALSE)
  paste(kept, collapse = "\n")
}

# The beginning of a text plus the stretch around `position`, in at most n characters.
cut_excerpt <- function(text, n, position = NA) {
  if (is.na(n) || nchar(text) <= n) {
    return(text)
  }
  head_length <- floor(n / 3)
  middle_length <- n - head_length
  if (is.na(position)) position <- floor(nchar(text) / 2)
  start <- position - floor(middle_length / 2)
  start <- max(head_length + 1, min(start, nchar(text) - middle_length + 1))
  end <- start + middle_length - 1
  paste0(
    substr(text, 1, head_length),
    if (start > head_length + 1) "\n[...]\n" else "",
    substr(text, start, end),
    if (end < nchar(text)) "\n[...]" else ""
  )
}
