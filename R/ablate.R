#' Remove a provision from a text, so that its absence is known
#'
#' Splits the text at article (or chapter) headings, drops every unit whose heading matches
#' `pattern`, and renumbers the remaining units and the references to them, so that no gap in the
#' numbering gives the deletion away. Sentences that refer to a removed article are dropped too.
#' With `mentions = "remove"` every sentence that names the provision is dropped as well; comparing
#' both versions separates a presumption ("trade agreements have this") from a mention ("the text
#' names it somewhere").
#'
#' The edit is mechanical. Check it with [ablation_report()] before sending anything to a model.
#'
#' @param text One document.
#' @param pattern Regular expression (case-insensitive) matched against the heading line and the
#'   line after it (where many documents put the title).
#' @param unit `"article"` or `"chapter"`.
#' @param mentions `"keep"` or `"remove"` (see above).
#' @param mention Regular expression for mentions (default: `pattern`).
#' @return A list: `text` (edited), `removed` (titles of removed units), `n_removed`,
#'   `n_mentions_removed`, `ok` (`TRUE` if something was removed) and `pos` (character position
#'   where the removed text began).
#' @seealso [ablate_docs()] for many documents and provisions at once.
#' @examples
#' a <- ablate(toy_agreements$text[1], "safeguard")
#' a$removed
#' cat(a$text)
#' @export
ablate <- function(text, pattern, unit = c("article", "chapter"), mentions = c("keep", "remove"),
                   mention = pattern) {
  if (!rlang::is_string(text)) cli::cli_abort("{.arg text} must be a single string (one document).")
  if (!rlang::is_string(pattern)) cli::cli_abort("{.arg pattern} must be a single regular expression.")
  unit <- match.arg(unit)
  mentions <- match.arg(mentions)
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  art_re <- "^\\s*(ARTICLE|Article|Art\\.)\\s+([0-9]+)([A-Za-z]?)\\b"
  chap_re <- "^\\s*(CHAPTER|Chapter)\\s+([0-9]+|[IVXLC]+)\\b"
  head_re <- if (unit == "article") art_re else chap_re
  is_head <- grepl(head_re, lines, perl = TRUE)
  nothing <- list(text = text, removed = character(), n_removed = 0L, n_mentions_removed = 0L, ok = FALSE, pos = NA)
  if (!any(is_head)) return(nothing)
  seg <- cumsum(is_head)                                   # 0 = text before the first heading
  title <- vapply(which(is_head), function(i) paste(lines[i], if (i < length(lines)) lines[i + 1] else ""), "")
  hit <- grepl(pattern, title, ignore.case = TRUE, perl = TRUE)
  # a heading line that is only a short title line (e.g. a table of contents) counts like the rest
  drop_seg <- which(hit)
  if (!length(drop_seg)) return(nothing)
  removed <- trimws(gsub("\\s+", " ", title[hit]))
  # article numbers inside removed units (all of them for a chapter), for renumbering
  art_num <- function(l) as.integer(sub(paste0(art_re, ".*$"), "\\2", l, perl = TRUE))
  is_art <- grepl(art_re, lines, perl = TRUE)
  gone_lines <- seg %in% drop_seg
  gone_art <- unique(art_num(lines[is_art & gone_lines]))
  all_art <- sort(unique(art_num(lines[is_art])))
  kept_art <- setdiff(all_art, gone_art)
  map <- stats::setNames(seq_along(kept_art), kept_art)    # old number -> new number
  first_gone <- which(gone_lines)[1]
  pos <- sum(nchar(lines[seq_len(first_gone - 1)]) + 1)      # where the removed text began
  lines <- lines[!gone_lines]
  if (unit == "chapter") {                                 # renumber chapters with Arabic numbers
    chap_nums <- suppressWarnings(as.integer(sub(paste0(chap_re, ".*$"), "\\2", lines, perl = TRUE)))
    ch <- grepl(chap_re, lines, perl = TRUE) & !is.na(chap_nums)
    if (any(ch)) {
      cm <- stats::setNames(seq_along(sort(unique(chap_nums[ch]))), sort(unique(chap_nums[ch])))
      renum <- function(l, n) sub("(CHAPTER|Chapter)(\\s+)[0-9]+", paste0("\\1\\2", cm[[as.character(n)]]), l)
      lines[ch] <- mapply(renum,
                          lines[ch], chap_nums[ch], USE.NAMES = FALSE)
    }
  }
  body <- paste(lines, collapse = "\n")
  # sentences that refer to a removed article go
  if (length(gone_art)) {
    ref_gone <- paste0("\\b(Articles?|Art\\.)\\s+(", paste(gone_art, collapse = "|"), ")\\b(?![.][0-9])")
    body <- drop_sentences(body, ref_gone)
  }
  n_ment <- 0L
  if (mentions == "remove" && !is.na(mention)) {
    before <- body
    body <- drop_sentences(body, mention)
    n_ment <- as.integer(nchar(before) > nchar(body))
  }
  # renumber articles everywhere (headings and references); placeholders avoid double replacement
  body <- gsub("\\b(Articles?|ARTICLE|Art\\.)(\\s+)([0-9]+)\\b(?![.][0-9])", "\\1\\2@@\\3@@", body, perl = TRUE)
  for (old in names(map)) body <- gsub(paste0("@@", old, "@@"), map[[old]], body, fixed = TRUE)
  body <- gsub("@@([0-9]+)@@", "\\1", body)
  list(text = body, removed = removed, n_removed = length(removed), n_mentions_removed = n_ment, ok = TRUE,
       pos = pos)
}

drop_sentences <- function(text, re) {
  paras <- strsplit(text, "\n", fixed = TRUE)[[1]]
  paras <- vapply(paras, function(p) {
    if (!grepl(re, p, ignore.case = TRUE, perl = TRUE)) return(p)
    s <- unlist(strsplit(p, "(?<=[.;:])\\s+(?=[A-Z(])", perl = TRUE))
    paste(s[!grepl(re, s, ignore.case = TRUE, perl = TRUE)], collapse = " ")
  }, "", USE.NAMES = FALSE)
  paste(paras, collapse = "\n")
}

#' Make the documents for a deletion test
#'
#' For each document and provision with a `pattern`, removes the provision (see [ablate()]). In the
#' edited version the provision is absent by construction; in the unedited version it is present,
#' because a unit dealing with it was found. No coding by hand is needed.
#'
#' @param docs A data frame with `id` and `text`.
#' @param provisions Output of [provisions()]; provisions without a `pattern` are skipped.
#' @param unit,mentions See [ablate()]. `mentions = c("keep", "remove")` makes both versions.
#' @param excerpt `NA` (whole texts) or a number of characters. With a number, the model sees an
#'   excerpt: the beginning of the document (title, preamble, table of contents) and the stretch
#'   where the removed unit was. Each edited excerpt gets a matching unedited excerpt of the same
#'   place, so the pair differs only by the removed unit. Much cheaper; but excerpts make the task
#'   easier, so error rates are a lower bound.
#' @return A tibble: `id`, `version`, `provision`, `mentions`, `text`, `removed`. The known presence
#'   per version and provision is in [ablation_truth()].
#' @examples
#' ab <- ablate_docs(toy_agreements, desta_core)
#' table(ab$version)
#' head(ablation_truth(ab))
#' @export
ablate_docs <- function(docs, provisions, unit = "article", mentions = "keep", excerpt = NA) {
  provisions <- as_provisions(provisions)
  check_df(docs, c("id", "text"), "docs")
  if (!all(mentions %in% c("keep", "remove"))) {
    cli::cli_abort("{.arg mentions} must be {.val keep}, {.val remove} or both.")
  }
  if (!is.na(excerpt) && (!is.numeric(excerpt) || excerpt < 200)) {
    cli::cli_abort("{.arg excerpt} must be {.code NA} or a number of characters (at least 200).")
  }
  if (all(is.na(provisions$pattern))) {
    cli::cli_abort("No provision has a {.field pattern}; the deletion test needs one per provision.")
  }
  p <- provisions[!is.na(provisions$pattern), ]
  out <- list()
  truth <- list()
  add <- function(...) out[[length(out) + 1]] <<- tibble::tibble(...)
  tr  <- function(...) truth[[length(truth) + 1]] <<- tibble::tibble(...)
  for (i in seq_len(nrow(docs))) {
    id <- as.character(docs$id[i])
    tx <- docs$text[i]
    for (k in seq_len(nrow(p))) {
      found <- FALSE
      for (mm in mentions) {
        a <- ablate(tx, p$pattern[k], unit = unit, mentions = mm, mention = p$mention[k])
        if (!a$ok) next
        found <- TRUE
        v <- paste0("without ", p$name[k], if (length(mentions) > 1) paste0(" (mentions ", mm, ")") else "")
        add(id = id, version = v, provision = p$name[k], mentions = mm,
            text = cut_excerpt(a$text, excerpt, a$pos), removed = paste(a$removed, collapse = " | "))
        tr(doc = id, version = v, provision = p$name[k], present = FALSE)
      }
      if (found && !is.na(excerpt)) {          # matching unedited excerpt of the same place
        v <- paste0("with ", p$name[k])
        add(id = id, version = v, provision = p$name[k], mentions = NA_character_,
            text = cut_excerpt(tx, excerpt, a$pos), removed = NA_character_)
        tr(doc = id, version = v, provision = p$name[k], present = TRUE)
      } else if (found) {
        tr(doc = id, version = "original", provision = p$name[k], present = TRUE)
      }
    }
    if (is.na(excerpt)) {
      add(id = id, version = "original", provision = NA_character_, mentions = NA_character_,
          text = tx, removed = NA_character_)
    }
  }
  d <- dplyr::bind_rows(out)
  tr <- dplyr::bind_rows(truth)
  if (!nrow(tr)) {
    cli::cli_warn(c("No pattern matched an article title in any document; nothing was removed.",
                    i = "Check {.field pattern} in the provisions and {.arg unit}."))
  }
  attr(d, "truth") <- tr
  d
}

cut_excerpt <- function(text, n, pos = NA) {
  if (is.na(n) || nchar(text) <= n) return(text)
  head_n <- floor(n / 3)
  head <- substr(text, 1, head_n)
  rest <- n - head_n
  if (is.na(pos)) pos <- floor(nchar(text) / 2)
  start <- max(head_n + 1, min(pos - floor(rest / 2), nchar(text) - rest + 1))
  paste0(head, if (start > head_n + 1) "\n[...]\n" else "", substr(text, start, start + rest - 1),
         if (start + rest - 1 < nchar(text)) "\n[...]" else "")
}

#' Check a deletion test before sending it
#'
#' One row per document and provision: was a unit found, what was removed, how much text went.
#' Read the `removed` column: a pattern that matches the wrong article is the most common mistake.
#'
#' @param ablated Output of [ablate_docs()].
#' @param docs The original documents.
#' @return A tibble: `doc`, `provision`, `mentions`, `removed` (titles of the removed units),
#'   `chars_sent` and `chars_original`.
#' @examples
#' ab <- ablate_docs(toy_agreements, desta_core)
#' ablation_report(ab, toy_agreements)
#' @export
ablation_report <- function(ablated, docs) {
  e <- ablated[ablated$version != "original", ]
  e <- e[startsWith(e$version, "without"), ]
  orig <- stats::setNames(nchar(docs$text), as.character(docs$id))
  tibble::tibble(doc = e$id, provision = e$provision, mentions = e$mentions, removed = e$removed,
                 chars_sent = nchar(e$text), chars_original = unname(orig[e$id]))
}

#' Known presence for a deletion test
#'
#' In an edited version the removed provision is absent (`present = FALSE`); in the unedited
#' version (or excerpt) it is present. Pass this table as `truth` to [disguise_test()].
#'
#' @param ablated Output of [ablate_docs()].
#' @return A tibble: `doc`, `version`, `provision`, `present`.
#' @examples
#' ablation_truth(ablate_docs(toy_agreements[1, ], desta_core))
#' @export
ablation_truth <- function(ablated) attr(ablated, "truth")
