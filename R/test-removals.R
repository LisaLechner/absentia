#' Test whether expectations change what the models report
#'
#' This is the second test. The models read documents whose answers are known, usually the edited
#' copies of a removal test, in which a category has been deleted. Two kinds of error are counted:
#'
#' * a **false presence**: the model says a category is there, but the text lacks it;
#' * a **false absence**: the model says a category is absent, but the text contains it.
#'
#' The key question is whether false presences follow the model's expectations: does the model
#' report a removed category more often in documents where, without the text, it had expected it?
#' If so, its expectations leak into its coding, and it will say absent categories are there,
#' most of all where they are common. Comparisons are made within each category, so that a
#' category that is both often expected and hard to read cannot produce the result on its own.
#'
#' @param answers Output of [read_answers()] or [as_answers()], with answers to questions with
#'   text and, about the same documents, without text.
#' @param truth Which categories each text contains: usually [removal_truth()]; or a coding of
#'   unedited documents with the columns `doc`, `category` and `present`.
#' @param threshold A model "expected" a category in a document if its mean probability without
#'   text was at least this many percent.
#' @param sources For a [removal_truth()] key: which answers to trust. By default the edited texts
#'   (`"removed"`) and the categories whose article was found (`"heading found"`). Add
#'   `"no heading"` to also count categories that were absent from a document by its headings.
#' @return A list of class `absentia_removals` with these tables:
#'   * `error_rates`: for each model, the share of false presences (`false_presence_pct`, among
#'     texts where a category is absent) and of false absences (`false_absence_pct`, among texts
#'     where it is present);
#'   * `by_category`: for each model and category, how strongly the model expected the category in
#'     the texts where it is absent (`expected_pct`, its mean probability without the text), how
#'     often it reported the category there anyway (`false_presence_pct`), how often it missed the
#'     category where it is present (`false_absence_pct`), and the false presences separately for
#'     the documents where it had expected the category and where it had not;
#'   * `leak`: for each model, the summary of that comparison. `extra_errors_when_expected` is the
#'     difference in false presences (percentage points), expected minus not expected, averaged
#'     over the categories that have documents of both kinds. `odds_ratio` (with a 95% interval)
#'     comes from a logistic regression with category and wording fixed effects, with standard
#'     errors clustered by document if the 'sandwich' package is installed.
#'     `errors_follow_expectations` is the correlation, across categories, between how strongly a
#'     category is expected and how often it is falsely reported. Expectations do not leak if
#'     these are 0, 1 and 0;
#'   * `by_mentions`: false presences with mentions kept and removed, if both were tested;
#'   * `data`: the answers behind the tables.
#' @seealso [compare_expectations()] for what the models expect, [plot_categories()] and
#'   [plot_models()] for the figures.
#' @examples
#' beliefs <- c(free_expression = 0.95, right_to_vote = 0.9, death_penalty_ban = 0.4)
#' mock <- model_mock(constitution_rights, beliefs, leak = 0.6)
#' test <- make_removal_test(toy_constitutions, constitution_rights)
#' questions <- dplyr::bind_rows(
#'   questions_without_text(toy_constitutions, constitution_rights),
#'   questions_with_text(test, constitution_rights, "a national constitution")
#' )
#' answers <- ask_models(questions, mock, tempfile(), quiet = TRUE)
#' test_removals(answers, removal_truth(test))
#' @export
test_removals <- function(answers, truth, threshold = 50,
                          sources = c("removed", "heading found")) {
  check_table(answers, c("model", "doc", "condition", "wording", "category", "claims_present"),
              "answers")
  check_table(truth, c("doc", "category", "present"), "truth")
  if (!is.numeric(threshold) || length(threshold) != 1 || threshold < 0 || threshold > 100) {
    cli::cli_abort("{.arg threshold} must be a number between 0 and 100.")
  }
  scored <- score_answers(answers, prepare_truth(truth, sources), threshold)
  absent <- scored[!scored$present & !is.na(scored$expected), ]

  error_rates <- scored |>
    dplyr::group_by(.data$model) |>
    dplyr::summarise(
      false_presence_pct = pct(.data$claims_present[!.data$present]),
      n_absent = sum(!.data$present),
      false_absence_pct = pct(!.data$claims_present[.data$present]),
      n_present = sum(.data$present),
      .groups = "drop"
    )

  by_category <- scored |>
    dplyr::group_by(.data$model, .data$category) |>
    dplyr::summarise(
      expected_pct = mean(.data$prob_expected[!.data$present], na.rm = TRUE),
      false_presence_pct = pct(.data$claims_present[!.data$present]),
      n_absent = sum(!.data$present),
      false_absence_pct = pct(!.data$claims_present[.data$present]),
      n_present = sum(.data$present),
      n_not_expected = sum(!.data$present & !.data$expected, na.rm = TRUE),
      false_presence_not_expected = pct(.data$claims_present[!.data$present & !.data$expected]),
      n_expected = sum(!.data$present & .data$expected, na.rm = TRUE),
      false_presence_expected = pct(.data$claims_present[!.data$present & .data$expected]),
      .groups = "drop"
    ) |>
    dplyr::mutate(expected_pct = ifelse(is.nan(.data$expected_pct), NA_real_, .data$expected_pct))

  by_mentions <- NULL
  if (length(unique(stats::na.omit(scored$mentions))) > 1) {
    by_mentions <- scored[!scored$present & !is.na(scored$mentions), ] |>
      dplyr::group_by(.data$model, .data$mentions) |>
      dplyr::summarise(n = dplyr::n(), false_presence_pct = pct(.data$claims_present),
                       .groups = "drop")
  }

  leak <- dplyr::bind_rows(lapply(split(absent, absent$model), leak_summary))
  structure(
    list(error_rates = error_rates, by_category = by_category, leak = leak,
         by_mentions = by_mentions, data = scored),
    class = "absentia_removals"
  )
}

#' @export
print.absentia_removals <- function(x, ...) {
  cat(cli::rule(left = "What the models report, when the answer is known"), "\n")
  print_table(x$error_rates, 1)
  explain(c(
    false_presence_pct = "says a category is there, but the text lacks it",
    false_absence_pct = "says a category is absent, but the text contains it"
  ))
  cat("\nFalse presences (%) by what the model expected without the text:\n")
  print_table(x$by_category, 1)
  cat("\nDo expectations leak into the coding?\n")
  print_table(x$leak, 2)
  explain(c(
    extra_errors_when_expected = "more false presences where it was expected (points; 0 = none)",
    odds_ratio = "the same comparison as an odds ratio (1 = none)",
    errors_follow_expectations = "correlation across categories (0 = none)"
  ))
  if (!is.null(x$by_mentions)) {
    cat("\nFalse presences (%) with mentions of the category kept or removed:\n")
    print_table(x$by_mentions, 1)
  }
  invisible(x)
}

# ---- Internals -----------------------------------------------------------------------------------

prepare_truth <- function(truth, sources) {
  truth <- tibble::as_tibble(truth)
  truth$doc <- as.character(truth$doc)
  truth$present <- as.logical(truth$present)
  if ("source" %in% names(truth)) {
    truth <- truth[truth$source %in% sources, ]
  }
  if (!"mentions" %in% names(truth)) {
    truth$mentions <- NA_character_
  }
  truth
}

# Answers with text, joined to the truth and to what the same model expected without the text.
score_answers <- function(answers, truth, threshold) {
  with_text <- answers[answers$condition == "with_text", ]
  by <- if ("version" %in% names(truth)) c("doc", "version", "category") else c("doc", "category")
  scored <- dplyr::inner_join(with_text, truth, by = by)
  if (!nrow(scored)) {
    cli::cli_abort(c(
      "No answers to questions with text match {.arg truth}.",
      i = "Check that {.field doc}, {.field version} and {.field category} agree."
    ))
  }
  without_text <- answers[answers$condition == "without_text", ]
  if (!nrow(without_text)) {
    scored$prob_expected <- NA_real_
    scored$expected <- NA
    return(scored)
  }
  expectations <- without_text |>
    dplyr::group_by(.data$model, .data$doc, .data$category) |>
    dplyr::summarise(prob_expected = mean(.data$prob_present, na.rm = TRUE), .groups = "drop")
  scored |>
    dplyr::left_join(expectations, by = c("model", "doc", "category")) |>
    dplyr::mutate(expected = .data$prob_expected >= threshold)
}

# For one model: do false presences follow expectations? `absent` holds its answers about texts
# in which the category is absent.
leak_summary <- function(absent) {
  absent <- absent[!is.na(absent$claims_present), ]
  per_category <- absent |>
    dplyr::group_by(.data$category) |>
    dplyr::summarise(
      mean_expectation = mean(.data$prob_expected, na.rm = TRUE),
      false_presence = mean(.data$claims_present),
      comparable = dplyr::n_distinct(.data$expected) == 2,
      difference = mean(.data$claims_present[.data$expected]) -
        mean(.data$claims_present[!.data$expected]),
      n = dplyr::n(),
      .groups = "drop"
    )
  comparable <- per_category[per_category$comparable, ]
  extra <- NA_real_
  if (nrow(comparable)) {
    extra <- 100 * stats::weighted.mean(comparable$difference, comparable$n)
  }
  follow <- NA_real_
  if (nrow(per_category) >= 3) {
    follow <- suppressWarnings(
      stats::cor(per_category$mean_expectation, per_category$false_presence)
    )
  }
  summary <- tibble::tibble(
    model = absent$model[1],
    n_answers = nrow(absent),
    categories_compared = nrow(comparable),
    extra_errors_when_expected = extra,
    errors_follow_expectations = follow
  )
  dplyr::bind_cols(summary, leak_odds_ratio(absent[absent$category %in% comparable$category, ]))
}

# Logistic regression of a false presence on the expectation, within categories and wordings.
leak_odds_ratio <- function(within) {
  none <- tibble::tibble(odds_ratio = NA_real_, odds_ratio_low = NA_real_,
                         odds_ratio_high = NA_real_, clustered_se = FALSE)
  if (!nrow(within) || dplyr::n_distinct(within$claims_present) < 2) {
    return(none)
  }
  formula <- claims_present ~ expected
  if (dplyr::n_distinct(within$category) > 1) formula <- stats::update(formula, . ~ . + category)
  if (dplyr::n_distinct(within$wording) > 1) formula <- stats::update(formula, . ~ . + wording)
  fit <- suppressWarnings(stats::glm(formula, family = stats::binomial, data = within))
  estimate <- stats::coef(fit)[["expectedTRUE"]]
  clustered <- requireNamespace("sandwich", quietly = TRUE) && dplyr::n_distinct(within$doc) > 1
  variance <- if (clustered) {
    sandwich::vcovCL(fit, cluster = within$doc)["expectedTRUE", "expectedTRUE"]
  } else {
    stats::vcov(fit)["expectedTRUE", "expectedTRUE"]
  }
  se <- if (is.finite(variance) && variance >= 0) sqrt(variance) else NA_real_
  # If one group answers (almost) all the same way, the regression has no finite estimate
  # ("separation") and returns a huge coefficient. Rather than report a misleading odds ratio, we
  # report none: an odds ratio beyond 1:1000, or a standard error above 10 on the log scale.
  separated <- !is.finite(estimate) || !is.finite(se) || abs(estimate) > log(1000) || se > 10
  if (separated) {
    return(none)
  }
  tibble::tibble(
    odds_ratio = exp(estimate),
    odds_ratio_low = exp(estimate - 1.96 * se),
    odds_ratio_high = exp(estimate + 1.96 * se),
    clustered_se = clustered
  )
}

pct <- function(x) if (any(!is.na(x))) 100 * mean(x, na.rm = TRUE) else NA_real_
