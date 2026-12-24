#' Define the categories you want to code
#'
#' Before testing a model, write down what you want it to code. A category is anything a document
#' may or may not contain: a guarantee of press freedom in a constitution, a pledge on climate
#' policy in a party manifesto, a dispute settlement mechanism in a treaty. The model reads each
#' category's `definition`, so write it as carefully as a coding rule.
#'
#' @param name Short names used in the model's answers and in all results: letters, digits and
#'   underscores, starting with a letter, and unique (e.g. `"free_press"`).
#' @param definition What counts as this category, in plain words, as the model will read it
#'   (e.g. `"a guarantee of freedom of the press or of the media"`).
#' @param heading A regular expression that finds the article (or chapter) on this category by its
#'   heading, ignoring case. Needed only for the removal test ([make_removal_test()]); use `NA`
#'   for categories you do not want to remove.
#' @param mention A regular expression for words that name the category anywhere in a text. Used
#'   only when the removal test also removes mentions (`mentions = "remove"`). Defaults to
#'   `heading`.
#' @param placebo `TRUE` for categories that no document of this kind contains, such as travel to
#'   other planets in a constitution. A model that says yes to a placebo agrees with questions
#'   rather than reading.
#' @return A tibble of class `absentia_categories` with the columns `name`, `definition`,
#'   `heading`, `mention` and `placebo`.
#' @seealso [constitution_rights] and [trade_provisions] for ready-made sets.
#' @examples
#' categories(
#'   name = c("free_press", "right_to_strike", "space_travel"),
#'   definition = c(
#'     "a guarantee of freedom of the press or of the media",
#'     "a right of workers to strike",
#'     "rules on travel to other planets"
#'   ),
#'   heading = c("\\bpress\\b|\\bmedia\\b", "strike", NA),
#'   placebo = c(FALSE, FALSE, TRUE)
#' )
#' @export
categories <- function(name, definition, heading = NA_character_, mention = heading,
                       placebo = FALSE) {
  check_names(name)
  n <- length(name)
  definition_ok <- is.character(definition) && length(definition) == n &&
    !anyNA(definition) && all(nzchar(trimws(definition)))
  if (!definition_ok) {
    cli::cli_abort("{.arg definition} needs a non-empty text for each of the {n} categor{?y/ies}.")
  }
  heading <- as.character(recycle_to(heading, n, "heading"))
  mention <- as.character(recycle_to(mention, n, "mention"))
  placebo <- as.logical(recycle_to(placebo, n, "placebo"))
  for (pattern in stats::na.omit(c(heading, mention))) {
    if (!is_valid_regex(pattern)) {
      cli::cli_abort("Not a valid regular expression: {.val {pattern}}.")
    }
  }
  out <- tibble::tibble(
    name = name, definition = definition, heading = heading, mention = mention, placebo = placebo
  )
  class(out) <- c("absentia_categories", class(out))
  out
}

#' @export
print.absentia_categories <- function(x, ...) {
  n_placebo <- sum(x[["placebo"]] %||% FALSE)
  n_heading <- sum(!is.na(x[["heading"]] %||% NA))
  cat(cli::format_inline(
    "{.cls absentia_categories}: {nrow(x)} categor{?y/ies}, {n_placebo} placebo, ",
    "{n_heading} with a heading pattern for the removal test"
  ), "\n")
  plain <- x
  class(plain) <- setdiff(class(plain), "absentia_categories")
  print(plain, ...)
  invisible(x)
}

check_names <- function(name) {
  if (!is.character(name) || !length(name) || anyNA(name)) {
    cli::cli_abort("{.arg name} must be a character vector without missing values.")
  }
  bad <- name[!grepl("^[A-Za-z][A-Za-z0-9_]*$", name)]
  if (length(bad)) {
    cli::cli_abort(c(
      "{.arg name} may hold letters, digits and underscores only, starting with a letter.",
      x = "Not allowed: {.val {bad}}."
    ))
  }
  repeated <- unique(name[duplicated(name)])
  if (length(repeated)) {
    cli::cli_abort("{.arg name} must be unique; repeated: {.val {repeated}}.")
  }
  invisible(name)
}

# Accept categories() output or a data frame with `name` and `definition`.
as_categories <- function(x, arg = "categories") {
  if (inherits(x, "absentia_categories")) {
    return(x)
  }
  if (!is.data.frame(x) || !all(c("name", "definition") %in% names(x))) {
    cli::cli_abort(paste(
      "{.arg {arg}} must be made with {.fn categories},",
      "or have the columns {.field name} and {.field definition}."
    ))
  }
  heading <- x$heading %||% NA_character_
  categories(x$name, x$definition, heading, x$mention %||% heading, x$placebo %||% FALSE)
}
