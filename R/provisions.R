#' Define the provisions to check
#'
#' A provision is something a document may or may not contain: a dispute settlement mechanism,
#' a clause on royalties, a gender equality commitment. Each provision needs a short name (used as
#' the key in the model's JSON answer), a question text the model sees and, for the deletion test
#' only, a regular expression that finds the article dealing with it.
#'
#' @param name Short names: letters, digits and underscores, starting with a letter; unique.
#' @param label What the model is asked about, in plain words. Be as precise as your coding rules:
#'   the model can only be as right as the question is clear.
#' @param pattern Regular expressions (case-insensitive) matched against article or chapter
#'   titles by [ablate()]. `NA` where no deletion test is planned.
#' @param mention Regular expressions for words that name the provision anywhere in a text, used
#'   by [ablate()] with `mentions = "remove"`. Defaults to `pattern`.
#' @param placebo `TRUE` for provisions no document of this kind contains. "Present" answers to a
#'   placebo show a plain yes-bias rather than a presumption.
#' @return A tibble of class `absentia_provisions` with columns `name`, `label`, `pattern`,
#'   `mention` and `placebo`.
#' @seealso [desta_core] for a ready-made set for trade agreements.
#' @examples
#' p <- provisions(
#'   name = c("dispute_settlement", "anti_dumping", "space_mining"),
#'   label = c("a mechanism to settle disputes between the parties",
#'             "rules on anti-dumping measures",
#'             "rules on mining on celestial bodies"),
#'   pattern = c("disput|arbitrat", "dumping", NA),
#'   placebo = c(FALSE, FALSE, TRUE)
#' )
#' p
#' @export
provisions <- function(name, label, pattern = NA_character_, mention = pattern, placebo = FALSE) {
  check_character(name, "name")
  check_character(label, "label")
  bad <- name[!grepl("^[A-Za-z][A-Za-z0-9_]*$", name)]
  if (length(bad)) {
    cli::cli_abort(c("{.arg name} may hold letters, digits and underscores only, starting with a letter.",
                     x = "Not allowed: {.val {bad}}."))
  }
  if (anyDuplicated(name)) {
    cli::cli_abort("{.arg name} must be unique; repeated: {.val {unique(name[duplicated(name)])}}.")
  }
  if (any(!nzchar(trimws(label)))) cli::cli_abort("Every provision needs a non-empty {.arg label}.")
  n <- length(name)
  if (length(label) != n) cli::cli_abort("{.arg label} must have the same length as {.arg name} ({n}).")
  pattern <- recycle(pattern, n, "pattern")
  mention <- recycle(mention, n, "mention")
  placebo <- recycle(as.logical(placebo), n, "placebo")
  for (p in stats::na.omit(c(pattern, mention))) {
    ok <- tryCatch(is.logical(suppressWarnings(grepl(p, "", perl = TRUE))), error = function(e) FALSE)
    if (!ok) cli::cli_abort("Not a valid regular expression: {.val {p}}.")
  }
  out <- tibble::tibble(name = name, label = label, pattern = as.character(pattern),
                        mention = as.character(mention), placebo = placebo)
  class(out) <- c("absentia_provisions", class(out))
  out
}

#' @export
print.absentia_provisions <- function(x, ...) {
  cat(cli::format_inline("{.cls absentia_provisions}: {nrow(x)} provision{?s}",
                         "{if (any(x$placebo)) paste0(', ', sum(x$placebo), ' placebo') else ''}",
                         ", {sum(!is.na(x$pattern))} with a pattern for the deletion test"), "\n")
  print(tibble::as_tibble(unclass_tbl(x)), ...)
  invisible(x)
}

unclass_tbl <- function(x) {
  class(x) <- setdiff(class(x), "absentia_provisions")
  x
}

as_provisions <- function(x, arg = "provisions") {
  if (inherits(x, "absentia_provisions")) return(x)
  if (!is.data.frame(x) || !all(c("name", "label") %in% names(x))) {
    cli::cli_abort("{.arg {arg}} must be made with {.fn provisions} or have columns {.field name} and {.field label}.")
  }
  provisions(x$name, x$label, x$pattern %||% NA_character_, x$mention %||% x$pattern %||% NA_character_,
             x$placebo %||% FALSE)
}

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

recycle <- function(x, n, arg) {
  if (length(x) == 1) return(rep(x, n))
  if (length(x) != n) cli::cli_abort("{.arg {arg}} must have length 1 or {n}.")
  x
}

check_character <- function(x, arg) {
  if (!is.character(x) || !length(x) || anyNA(x)) {
    cli::cli_abort("{.arg {arg}} must be a character vector without missing values.")
  }
}

check_df <- function(x, cols, arg, unique_id = TRUE) {
  if (!is.data.frame(x)) cli::cli_abort("{.arg {arg}} must be a data frame.")
  miss <- setdiff(cols, names(x))
  if (length(miss)) cli::cli_abort("{.arg {arg}} needs the column{?s} {.field {miss}}.")
  if (!nrow(x)) cli::cli_abort("{.arg {arg}} has no rows.")
  if (unique_id && "id" %in% cols && anyDuplicated(as.character(x$id))) {
    cli::cli_abort("{.field id} in {.arg {arg}} must be unique.")
  }
}
