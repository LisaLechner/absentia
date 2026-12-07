#' Define the provisions to check
#'
#' A provision is something a document may or may not contain: a dispute settlement mechanism,
#' a clause on royalties, a gender equality commitment. Each needs a short name (used as the JSON key
#' in the model's answer), a question text the model sees, and optionally a regular expression that
#' finds the article or chapter dealing with it (needed only for the deletion test, [ablate_docs()]).
#'
#' @param name Short names, letters, digits and underscores only.
#' @param label What the model is asked about, in plain words.
#' @param pattern Regular expressions (case-insensitive) matched against article or chapter titles.
#'   `NA` where no deletion test is planned.
#' @param mention Optional regular expressions for words that name the provision anywhere in the
#'   text. Used by [ablate_docs()] with `mentions = "remove"`. Defaults to `pattern`.
#' @param placebo `TRUE` for provisions no document of this kind contains. Answers "present" on a
#'   placebo show a plain yes-bias, not a presumption.
#' @return A tibble of class `absentia_provisions`.
#' @examples
#' provisions(
#'   name = c("dispute_settlement", "anti_dumping", "space_mining"),
#'   label = c("a mechanism to settle disputes between the parties",
#'             "rules on anti-dumping measures",
#'             "rules on mining on celestial bodies"),
#'   pattern = c("dispute", "anti-?dumping", NA),
#'   placebo = c(FALSE, FALSE, TRUE))
#' @export
provisions <- function(name, label, pattern = NA_character_, mention = pattern, placebo = FALSE) {
  if (any(!grepl("^[A-Za-z][A-Za-z0-9_]*$", name))) stop("names: letters, digits and underscores only")
  if (anyDuplicated(name)) stop("names must be unique")
  p <- tibble::tibble(name = name, label = label, pattern = pattern, mention = mention, placebo = placebo)
  class(p) <- c("absentia_provisions", class(p))
  p
}

as_provisions <- function(x) {
  if (inherits(x, "absentia_provisions")) return(x)
  x <- tibble::as_tibble(x)
  for (k in c("pattern", "mention")) if (is.null(x[[k]])) x[[k]] <- if (k == "mention") x$pattern %||% NA_character_ else NA_character_
  if (is.null(x$placebo)) x$placebo <- FALSE
  provisions(x$name, x$label, x$pattern, x$mention, x$placebo)
}

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a
