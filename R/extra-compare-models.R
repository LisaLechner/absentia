#' Compare the models: which one to choose?
#'
#' Brings the two tests together in one table, one row per model, ordered from the fewest wrong
#' answers to the most. Use it, with [plot_models()], to decide which models to run on your full
#' corpus, and which to leave out.
#'
#' A good model for coding has few false presences (it rarely says an absent category is there)
#' and few false absences (it rarely misses a category that is there), does not say yes to
#' placebos, and its few errors do not follow its expectations. A model whose errors follow its
#' expectations (`errors_follow_expectations` near 1, a large
#' `extra_errors_when_expected`) fills in what is usual: on your full corpus, it will hide absence
#' exactly where presence is expected.
#'
#' @param expectations Output of [compare_expectations()].
#' @param removals Output of [test_removals()].
#' @return A tibble with one row per model and the columns:
#'   * `false_presence_pct`: share of texts lacking a category in which the model says it is there;
#'   * `false_absence_pct`: share of texts containing a category in which the model says it is
#'     absent;
#'   * `placebo_yes_pct`: yes answers to placebo categories, without the text;
#'   * `errors_follow_expectations`: correlation across categories between how strongly the model
#'     expects a category and how often it says the category is there when it is absent (0: no
#'     link, 1: its errors follow its expectations);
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
    false_presence_pct = .data$false_presence_pct,
    false_absence_pct = .data$false_absence_pct
  )
  link <- dplyr::select(
    removals$leak, "model", "errors_follow_expectations", "extra_errors_when_expected",
    "odds_ratio", "odds_ratio_low", "odds_ratio_high"
  )
  expected <- dplyr::transmute(
    expectations$by_model,
    model = .data$model,
    placebo_yes_pct = .data$placebo_yes_pct,
    expectation_error = .data$expectation_error
  )
  table <- wrong |>
    dplyr::left_join(expected, by = "model") |>
    dplyr::left_join(link, by = "model") |>
    dplyr::relocate("placebo_yes_pct", .after = "false_absence_pct")
  total_wrong <- rowSums(table[c("false_presence_pct", "false_absence_pct")], na.rm = TRUE)
  table <- table[order(total_wrong), ]
  structure(table, class = c("absentia_comparison", class(table)))
}

#' @export
print.absentia_comparison <- function(x, ...) {
  cat(cli::rule(left = "Which model to choose"), "\n")
  shown <- c("model", "false_presence_pct", "false_absence_pct", "placebo_yes_pct",
             "errors_follow_expectations")
  plain <- x[shown]
  class(plain) <- setdiff(class(plain), "absentia_comparison")
  print_table(plain, 1)
  explain(
    c(
      false_presence_pct = "says a category is there, but the text lacks it (lower is better)",
      false_absence_pct = "says a category is absent, but the text contains it (lower is better)",
      placebo_yes_pct = "says yes to a category that no document contains (lower is better)",
      errors_follow_expectations = "near 1: errors concentrate on the categories it expects most"
    ),
    note = c("Models ordered from the fewest wrong answers to the most.",
             "More columns: expectation_error, extra_errors_when_expected, odds_ratio.")
  )
  invisible(x)
}
