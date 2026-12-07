# Small helpers used across the package: input checks and the null default.

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

# Stop unless `x` is a data frame with the columns `cols` (and, if asked, a unique `id`).
check_table <- function(x, cols, arg, unique_id = FALSE) {
  if (!is.data.frame(x)) {
    cli::cli_abort("{.arg {arg}} must be a data frame.")
  }
  missing_cols <- setdiff(cols, names(x))
  if (length(missing_cols)) {
    cli::cli_abort("{.arg {arg}} needs {cli::qty(missing_cols)}column{?s} {.field {missing_cols}}.")
  }
  if (!nrow(x)) {
    cli::cli_abort("{.arg {arg}} has no rows.")
  }
  if (unique_id && anyDuplicated(as.character(x$id))) {
    cli::cli_abort("The {.field id} column of {.arg {arg}} must be unique.")
  }
  invisible(x)
}

check_string <- function(x, arg) {
  if (!rlang::is_string(x) || !nzchar(x)) {
    cli::cli_abort("{.arg {arg}} must be a single, non-empty string.")
  }
  invisible(x)
}

check_whole_number <- function(x, arg, min = 1) {
  if (!is.numeric(x) || length(x) != 1 || is.na(x) || x < min || x != round(x)) {
    cli::cli_abort("{.arg {arg}} must be a whole number of at least {min}.")
  }
  invisible(x)
}

check_wordings <- function(wordings) {
  wordings <- unique(wordings)
  if (!length(wordings) || !all(wordings %in% c("contains", "lacks"))) {
    cli::cli_abort("{.arg wordings} must be {.val contains}, {.val lacks} or both.")
  }
  wordings
}

is_valid_regex <- function(pattern) {
  tryCatch(
    is.logical(suppressWarnings(grepl(pattern, "", perl = TRUE))),
    error = function(e) FALSE
  )
}

# Repeat a length-one argument, or check that it has length n.
recycle_to <- function(x, n, arg) {
  if (length(x) == 1) {
    return(rep(x, n))
  }
  if (length(x) != n) {
    cli::cli_abort("{.arg {arg}} must have length 1 or {n}.")
  }
  x
}

# Text shown inside cli messages as it is: braces are not read as code.
cli_escape <- function(x) gsub("}", "}}", gsub("{", "{{", x, fixed = TRUE), fixed = TRUE)
