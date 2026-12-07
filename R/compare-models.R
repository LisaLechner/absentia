#' Compare the models: which one to choose?
#'
#' Brings the two tests together in one table, one row per model, ordered from the fewest wrong
#' answers to the most. Use it, with [plot_models()], to decide which models to run on your full
#' corpus, and which to leave out.
#'
#' A good model for coding reports few missing categories, misses few categories that are there,
#' does not say yes to placebos, and its few wrong reports do not follow its expectations. A model
#' whose wrong reports follow its expectations (`errors_follow_expectations` near 1, a large
#' `extra_errors_when_expected`) fills in what is usual: on your full corpus, it will hide absence
#' exactly where presence is expected.
#'
#' @param expectations Output of [compare_expectations()].
#' @param removals Output of [test_removals()].
#' @return A tibble with one row per model and the columns:
#'   * `says_yes_but_absent_pct`: share of texts lacking a category in which the model reports it
#'     (false presence);
#'   * `says_no_but_there_pct`: share of texts containing a category in which it does not report
#'     it (false absence);
#'   * `placebo_yes_pct`: yes answers to placebo categories, without the text;
#'   * `errors_follow_expectations`: correlation across categories between how strongly the model
#'     expects a category and how often it reports it when missing (0: no link, 1: its errors
#'     follow its expectations);
#'   * `extra_errors_when_expected`, `odds_ratio`, `odds_ratio_low`, `odds_ratio_high`: the same
#'     link within categories (see [test_removals()]);
#'   * `expectation_error`: how far the model's expectations are from the true shares
#'     (percentage points).
#' @seealso [plot_models()] for the figure.
#' @export
compare_models <- function(expectations, removals) {
  check_class(expectations, "absentia_expectations", "compare_expectations")
  check_class(removals, "absentia_removals", "test_removals")
  wrong <- dplyr::transmute(
    removals$error_rates,
    model = .data$model,
    says_yes_but_absent_pct = .data$false_presence_pct,
    says_no_but_there_pct = .data$false_absence_pct
  )
  link <- dplyr::select(
    removals$leak, "model", "errors_follow_expectations", "extra_errors_when_expected",
    "odds_ratio", "odds_ratio_low", "odds_ratio_high"
  )
  presumptions <- dplyr::transmute(
    expectations$by_model,
    model = .data$model,
    placebo_yes_pct = .data$placebo_yes_pct,
    expectation_error = .data$mean_abs_error
  )
  table <- wrong |>
    dplyr::left_join(presumptions, by = "model") |>
    dplyr::left_join(link, by = "model") |>
    dplyr::relocate("placebo_yes_pct", .after = "says_no_but_there_pct")
  total_wrong <- rowSums(table[c("says_yes_but_absent_pct", "says_no_but_there_pct")], na.rm = TRUE)
  table <- table[order(total_wrong), ]
  structure(table, class = c("absentia_comparison", class(table)))
}

#' @export
print.absentia_comparison <- function(x, ...) {
  cat(cli::rule(left = "Which model to choose"), "\n")
  plain <- x
  class(plain) <- setdiff(class(plain), "absentia_comparison")
  print_table(plain, 1)
  explain(
    "Ordered from the fewest wrong answers to the most.",
    "says_yes_but_absent_pct: reports a category the text lacks (false presence).",
    "says_no_but_there_pct: misses a category the text contains (false absence).",
    "placebo_yes_pct: says yes to a category no document has. Lower is better for all three.",
    "errors_follow_expectations near 1, or extra_errors_when_expected well above 0: the model",
    "fills in what it expects, so its wrong reports concentrate on common categories."
  )
  invisible(x)
}
