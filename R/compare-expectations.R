#' Compare what the models expect with what the documents contain
#'
#' This is the first test: before a model reads anything, what does it assume? For each model and
#' category, it compares the share of documents the model expects to contain the category (from
#' the questions without text) with the share that actually does.
#'
#' A model that expects too much is not necessarily a bad coder; what matters is whether its
#' expectations change what it reports when it reads, which [test_removals()] measures. But the
#' comparison shows how strong and how accurate each model's assumptions are, and two checks flag
#' models that simply agree with questions: yes answers to placebo categories, and answers that
#' change with the wording ("contains" or "lacks").
#'
#' @param answers Output of [read_answers()] or [as_answers()]; the answers without text are used.
#' @param truth How often each category really occurs. One of:
#'   * a coding of the same documents, with columns `doc`, `category` and `present` (as in
#'     [toy_constitutions_coding]);
#'   * the answer key of a removal test, [removal_truth()], which codes presence by headings;
#'   * known shares in a population your documents are drawn from, with columns `category` and
#'     `share` in percent (as in [trade_provision_shares]).
#'
#'   Placebo categories count as never present.
#' @param categories Output of [categories()], to identify placebo categories.
#' @return A list of class `absentia_expectations` with two tables:
#'   * `by_category`: for each model and category, the `true_share` (%), the `expected_share`
#'     (the model's mean probability, %), the share of `claims_present` answers (%), and the
#'     `gap` between expected and true share (percentage points);
#'   * `by_model`: for each model, the `bias` (mean gap: above zero, the model expects categories
#'     more often than they occur), the `expectation_error` (mean distance from the true shares),
#'     the `rank_correlation` (does the model know which categories are common and which rare?),
#'     `placebo_yes_pct` (yes answers to placebo categories) and `wording_agreement_pct` (how
#'     often the "contains" and "lacks" questions lead to the same claim).
#' @seealso [test_removals()] for the second test, [plot_expectations()] for the figure.
#' @examples
#' beliefs <- c(free_expression = 0.95, right_to_vote = 0.9, death_penalty_ban = 0.4)
#' mock <- model_mock(constitution_rights, beliefs)
#' questions <- questions_without_text(toy_constitutions, constitution_rights)
#' answers <- ask_models(questions, mock, tempfile(), quiet = TRUE)
#' compare_expectations(answers, toy_constitutions_coding, constitution_rights)
#' @export
compare_expectations <- function(answers, truth, categories = NULL) {
  check_table(answers, c("model", "doc", "condition", "wording", "category", "claims_present",
                         "prob_present"), "answers")
  expected <- answers[answers$condition == "without_text", ]
  if (!nrow(expected)) {
    cli::cli_abort("{.arg answers} holds no answers to questions without text.")
  }
  if (all(is.na(expected$prob_present))) {
    cli::cli_abort("The answers to questions without text carry no probabilities.")
  }
  placebos <- character()
  if (!is.null(categories)) {
    categories <- as_categories(categories)
    placebos <- categories$name[categories$placebo]
  }

  by_category <- expected |>
    dplyr::group_by(.data$model, .data$category) |>
    dplyr::summarise(
      expected_share = mean(.data$prob_present, na.rm = TRUE),
      claims_present = 100 * mean(.data$claims_present, na.rm = TRUE),
      n_answers = dplyr::n(),
      .groups = "drop"
    ) |>
    dplyr::left_join(true_shares(truth, expected$doc), by = "category") |>
    dplyr::mutate(
      placebo = .data$category %in% placebos,
      true_share = ifelse(.data$placebo & is.na(.data$true_share), 0, .data$true_share),
      gap = .data$expected_share - .data$true_share
    ) |>
    dplyr::relocate("true_share", .after = "category")

  by_model <- by_category |>
    dplyr::group_by(.data$model) |>
    dplyr::summarise(
      bias = mean(.data$gap[!.data$placebo], na.rm = TRUE),
      expectation_error = mean(abs(.data$gap[!.data$placebo]), na.rm = TRUE),
      rank_correlation = spearman(.data$expected_share[!.data$placebo],
                                  .data$true_share[!.data$placebo]),
      placebo_yes_pct = mean(.data$claims_present[.data$placebo]),
      .groups = "drop"
    ) |>
    dplyr::mutate(placebo_yes_pct = ifelse(is.nan(.data$placebo_yes_pct), NA_real_,
                                           .data$placebo_yes_pct)) |>
    dplyr::left_join(wording_agreement(expected), by = "model")

  structure(list(by_category = by_category, by_model = by_model),
            class = "absentia_expectations")
}

#' @export
print.absentia_expectations <- function(x, ...) {
  cat(cli::rule(left = "What the models expect, before reading"), "\n")
  print_table(x$by_model, 1)
  explain(c(
    bias = "expected minus true share, averaged (percentage points; above 0: expects too much)",
    expectation_error = "average distance between expected and true shares",
    rank_correlation = "does the model know which categories are common? (1 = perfect order)",
    placebo_yes_pct = "says yes to a category that no document contains",
    wording_agreement_pct = "gives the same answer whether asked 'contains' or 'lacks'"
  ))
  cat("\nBy category (shares in %):\n")
  print_table(x$by_category[c("model", "category", "true_share", "expected_share", "gap",
                              "n_answers")], 1)
  invisible(x)
}

# ---- Internals -----------------------------------------------------------------------------------

# The share (%) of documents with each category, from a coding, a removal key or known shares.
true_shares <- function(truth, docs_asked) {
  if (!is.data.frame(truth)) {
    cli::cli_abort("{.arg truth} must be a data frame.")
  }
  truth <- tibble::as_tibble(truth)
  if (all(c("category", "share") %in% names(truth))) {
    if (all(truth$share <= 1, na.rm = TRUE)) {
      cli::cli_warn("{.field share} should be in percent (0-100), not a proportion.")
    }
    return(dplyr::transmute(truth, category = .data$category, true_share = .data$share))
  }
  check_table(truth, c("doc", "category", "present"), "truth")
  if ("source" %in% names(truth)) {
    truth <- truth[truth$source != "removed", ]   # only unedited documents
  }
  truth |>
    dplyr::mutate(doc = as.character(.data$doc)) |>
    dplyr::filter(.data$doc %in% docs_asked) |>
    dplyr::distinct(.data$doc, .data$category, .keep_all = TRUE) |>
    dplyr::group_by(.data$category) |>
    dplyr::summarise(true_share = 100 * mean(as.logical(.data$present), na.rm = TRUE),
                     .groups = "drop")
}

# How often the "contains" and "lacks" questions about the same document lead to the same claim.
wording_agreement <- function(expected) {
  paired <- expected |>
    dplyr::select("model", "doc", "category", "repetition", "wording", "claims_present") |>
    tidyr::pivot_wider(names_from = "wording", values_from = "claims_present",
                       values_fn = function(x) x[1])
  if (!all(c("contains", "lacks") %in% names(paired))) {
    return(tibble::tibble(model = unique(expected$model), wording_agreement_pct = NA_real_))
  }
  paired |>
    dplyr::group_by(.data$model) |>
    dplyr::summarise(
      wording_agreement_pct = 100 * mean(.data$contains == .data$lacks, na.rm = TRUE),
      .groups = "drop"
    )
}

spearman <- function(x, y) {
  complete <- stats::complete.cases(x, y)
  if (sum(complete) < 3) {
    return(NA_real_)
  }
  suppressWarnings(stats::cor(x[complete], y[complete], method = "spearman"))
}

# Print a table with rounded numbers and without row numbers.
print_table <- function(table, digits) {
  round_it <- function(x) round(x, digits)
  rounded <- dplyr::mutate(table, dplyr::across(dplyr::where(is.double), round_it))
  print(as.data.frame(rounded), row.names = FALSE)
}

# Print what each column means, one column per line.
explain <- function(meanings, note = NULL) {
  width <- max(nchar(names(meanings)))
  cat(paste0("  ", formatC(names(meanings), width = -width), "  ", meanings), sep = "\n")
  if (!is.null(note)) cat(paste0("  ", note), sep = "\n")
}
