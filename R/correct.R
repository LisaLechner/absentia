#' Correct a model's coding for its known errors
#'
#' After the test, you know how often a model is wrong for each category: how often it reports a
#' category the text lacks (false presence) and misses one the text contains (false absence), and
#' how much more often it does so where it expected the category before reading. These two
#' functions use those error rates to correct the model's coding of your full set of documents.
#'
#' * `correct_shares()` corrects the share of documents that contain each category. The observed
#'   share mixes true presences with false presences; with the error rates, the true share can be
#'   recovered (Rogan and Gladen 1978), separately for documents where the model expected the
#'   category and where it did not.
#' * `correct_coding()` gives, for every document and category, the probability that the category
#'   is really present, given what the model said, what it expected, the error rates and the
#'   corrected share. Use these probabilities as weights, or to draw several corrected versions of
#'   the coding for a regression (multiple imputation; see the vignette `own-models`).
#'
#' Both rest on one assumption: the model makes the same errors in your documents as in the test,
#' for the same category and expectation. The test documents should therefore resemble your
#' documents. For regression estimates that hold without this assumption, hand-code a random
#' sample of your documents and combine it with the model's coding, for example with
#' design-based supervised learning (R package 'dsl').
#'
#' @param coding The model's answers for your documents, from [read_answers()] or
#'   [as_answers()]: answers with the text (`condition = "with_text"`), and, to correct by
#'   expectation, answers without the text (`"without_text"`) for the same documents. Several
#'   answers per document and category (both wordings, repetitions) count as a majority vote; a
#'   tie counts as present.
#' @param removals Output of [test_removals()]: the test that gives the error rates. It must
#'   include the models in `coding`.
#' @param threshold A model expected a category in a document if its mean probability without the
#'   text was at least this many percent, as in [test_removals()].
#' @param min_n Error rates based on fewer test answers than this are pooled: first over
#'   expectation, then over categories.
#' @param draws `correct_shares()`: number of simulation draws for the 90% interval.
#' @param seed `correct_shares()`: random seed for the draws.
#' @return `correct_shares()`: a tibble with one row per model and category: `n_docs`,
#'   `observed_pct` (share coded present), `corrected_pct`, `corrected_low` and `corrected_high`
#'   (90% interval), and the error rates used, `false_presence_pct` and `false_absence_pct`
#'   (averaged over expectation). `corrected_pct` is `NA` where the model is no better than
#'   chance (false presence and false absence add up to 100% or more).
#'
#'   `correct_coding()`: a tibble with one row per model, document and category: `claims_present`
#'   (the model's majority answer), `expected` (`NA` without answers without the text), and
#'   `prob_present`, the corrected probability that the category is present.
#' @references Rogan, W. J., and Gladen, B. (1978). Estimating prevalence from the results of a
#'   screening test. American Journal of Epidemiology, 107(1), 71-76.
#'   \doi{10.1093/oxfordjournals.aje.a112510}
#' @seealso [test_removals()] for the error rates, [compare_models()] to choose a model first.
#' @examples
#' # The test: a removal test on the invented constitutions, with a simulated model.
#' mock <- model_mock(constitution_rights, c(free_expression = 0.95, environment = 0.7),
#'                    leak = 0.6, label = "Mock")
#' test <- make_removal_test(toy_constitutions, constitution_rights)
#' questions <- rbind(
#'   questions_without_text(toy_constitutions, constitution_rights, repetitions = 1),
#'   questions_with_text(test, constitution_rights, "a national constitution")
#' )
#' answers <- ask_models(questions, mock, tempfile(fileext = ".jsonl"), quiet = TRUE)
#' removals <- test_removals(answers, removal_truth(test))
#'
#' # The coding to correct: here the same model's answers for the unedited constitutions.
#' coding <- answers[is.na(answers$version) | answers$version == "original", ]
#' correct_shares(coding, removals)
#' head(correct_coding(coding, removals))
#' @export
correct_shares <- function(coding, removals, threshold = 50, min_n = 10, draws = 1000,
                           seed = 1) {
  cells <- coded_cells(coding, threshold)
  rates <- error_rates_by_cell(removals, cells, threshold, min_n)
  check_whole_number(draws, "draws")

  groups <- cells |>
    dplyr::group_by(.data$model, .data$category, .data$group) |>
    dplyr::summarise(n = dplyr::n(), yes = sum(.data$claims_present), .groups = "drop") |>
    dplyr::left_join(rates, by = c("model", "category", "group"))

  results <- lapply(split(groups, list(groups$model, groups$category), drop = TRUE), function(g) {
    point <- sum(g$n * rogan_gladen(g$yes / g$n, g$fp, g$fa)) / sum(g$n)
    simulated <- withr::with_seed(seed, vapply(seq_len(draws), function(i) {
      q <- stats::rbeta(nrow(g), g$yes + 0.5, g$n - g$yes + 0.5)
      fp <- stats::rbeta(nrow(g), g$fp_k + 0.5, g$fp_n - g$fp_k + 0.5)
      fa <- stats::rbeta(nrow(g), g$fa_k + 0.5, g$fa_n - g$fa_k + 0.5)
      sum(g$n * rogan_gladen(q, fp, fa)) / sum(g$n)
    }, 0))
    tibble::tibble(
      model = g$model[1],
      category = g$category[1],
      n_docs = sum(g$n),
      observed_pct = 100 * sum(g$yes) / sum(g$n),
      corrected_pct = 100 * point,
      corrected_low = 100 * unname(stats::quantile(simulated, 0.05, na.rm = TRUE)),
      corrected_high = 100 * unname(stats::quantile(simulated, 0.95, na.rm = TRUE)),
      false_presence_pct = 100 * sum(g$n * g$fp) / sum(g$n),
      false_absence_pct = 100 * sum(g$n * g$fa) / sum(g$n)
    )
  })
  shares <- dplyr::bind_rows(results)
  useless <- is.na(shares$corrected_pct)
  if (any(useless)) {
    cli::cli_warn(c(
      "No correction for {sum(useless)} model-category pair{?s}: no better than chance.",
      i = "Do not use this model for {.val {unique(shares$category[useless])}}."
    ))
    shares$corrected_low[useless] <- NA_real_
    shares$corrected_high[useless] <- NA_real_
  }
  dplyr::arrange(shares, .data$model, .data$category)
}

#' @rdname correct_shares
#' @export
correct_coding <- function(coding, removals, threshold = 50, min_n = 10) {
  cells <- coded_cells(coding, threshold)
  rates <- error_rates_by_cell(removals, cells, threshold, min_n)

  # The true share within each expectation group: the prior for each document.
  priors <- cells |>
    dplyr::group_by(.data$model, .data$category, .data$group) |>
    dplyr::summarise(q = mean(.data$claims_present), .groups = "drop") |>
    dplyr::left_join(rates, by = c("model", "category", "group")) |>
    dplyr::mutate(prior = rogan_gladen(.data$q, .data$fp, .data$fa),
                  # a share of exactly 0 or 1 would rule out the other answer for every document
                  prior = pmin(pmax(.data$prior, 0.01), 0.99))

  coded <- dplyr::left_join(cells, priors[c("model", "category", "group", "prior", "fp", "fa")],
                            by = c("model", "category", "group"))
  says_yes <- coded$claims_present
  yes_if_present <- ifelse(says_yes, 1 - coded$fa, coded$fa)
  yes_if_absent <- ifelse(says_yes, coded$fp, 1 - coded$fp)
  coded$prob_present <- yes_if_present * coded$prior /
    (yes_if_present * coded$prior + yes_if_absent * (1 - coded$prior))

  tibble::as_tibble(coded[c("model", "doc", "category", "claims_present", "expected",
                            "prob_present")])
}

# ---- Internals -----------------------------------------------------------------------------------

# Rogan-Gladen: the true share from the observed share and the two error rates, kept in [0, 1].
# NA where the test is no better than chance.
rogan_gladen <- function(q, fp, fa) {
  informative <- 1 - fp - fa
  share <- (q - fp) / informative
  share[informative <= 0] <- NA_real_
  pmin(pmax(share, 0), 1)
}

# One row per model, document and category: the majority answer with the text, and whether the
# model expected the category without it. `group` is "expected", "not expected" or "all".
coded_cells <- function(coding, threshold) {
  check_table(coding, c("model", "doc", "condition", "category", "claims_present"), "coding")
  with_text <- coding[coding$condition == "with_text" & !is.na(coding$claims_present), ]
  if (!nrow(with_text)) {
    cli::cli_abort("{.arg coding} has no answers with the text ({.val with_text}).")
  }
  cells <- with_text |>
    dplyr::group_by(.data$model, .data$doc, .data$category) |>
    dplyr::summarise(claims_present = mean(.data$claims_present) >= 0.5, .groups = "drop")
  expected <- expectations_by_doc(coding, threshold)
  if (is.null(expected)) {
    cli::cli_inform(c(
      i = "No answers without the text: error rates are not split by expectation.",
      " " = "Ask the model about each document without its text to correct by expectation."
    ))
    cells$expected <- NA
  } else {
    cells <- dplyr::left_join(cells, expected, by = c("model", "doc", "category"))
  }
  cells$group <- ifelse(is.na(cells$expected), "all",
                        ifelse(cells$expected, "expected", "not expected"))
  cells
}

expectations_by_doc <- function(answers, threshold) {
  without <- answers[answers$condition == "without_text" & !is.na(answers$prob_present), ]
  if (!nrow(without)) {
    return(NULL)
  }
  without |>
    dplyr::group_by(.data$model, .data$doc, .data$category) |>
    dplyr::summarise(expected = mean(.data$prob_present) >= threshold, .groups = "drop")
}

# Error rates from the test, for each model, category and expectation group that occurs in the
# coding. Cells with fewer than `min_n` test answers are pooled over expectation, then over
# categories. Counts are kept for the simulation in correct_shares().
error_rates_by_cell <- function(removals, cells, threshold, min_n) {
  check_class(removals, "absentia_removals", "test_removals")
  check_whole_number(min_n, "min_n")
  test <- removals$data
  test <- test[test$condition == "with_text" & !is.na(test$claims_present) &
                 !is.na(test$present), ]
  missing_models <- setdiff(unique(cells$model), unique(test$model))
  if (length(missing_models)) {
    cli::cli_abort("The test has no answers from {.val {missing_models}}.")
  }
  # The same majority vote as in the coding, per tested text.
  test <- test |>
    dplyr::group_by(.data$model, .data$doc, .data$version, .data$category, .data$present,
                    .data$expected) |>
    dplyr::summarise(claims_present = mean(.data$claims_present) >= 0.5, .groups = "drop")

  count_errors <- function(data) {
    dplyr::summarise(
      data,
      fp_k = sum(!.data$present & .data$claims_present), fp_n = sum(!.data$present),
      fa_k = sum(.data$present & !.data$claims_present), fa_n = sum(.data$present),
      .groups = "drop"
    )
  }
  by_group <- test |>
    dplyr::filter(!is.na(.data$expected)) |>
    dplyr::mutate(group = ifelse(.data$expected, "expected", "not expected")) |>
    dplyr::group_by(.data$model, .data$category, .data$group) |>
    count_errors()
  by_category <- test |>
    dplyr::group_by(.data$model, .data$category) |>
    count_errors()
  by_model <- test |>
    dplyr::group_by(.data$model) |>
    count_errors()

  needed <- dplyr::distinct(cells, .data$model, .data$category, .data$group)
  rates <- needed |>
    dplyr::left_join(by_group, by = c("model", "category", "group")) |>
    dplyr::left_join(by_category, by = c("model", "category"), suffix = c("", "_category")) |>
    dplyr::left_join(by_model, by = "model", suffix = c("", "_model"))
  for (kind in c("fp", "fa")) {
    k <- paste0(kind, "_k")
    n <- paste0(kind, "_n")
    pool_category <- is.na(rates[[n]]) | rates[[n]] < min_n
    rates[[k]][pool_category] <- rates[[paste0(k, "_category")]][pool_category]
    rates[[n]][pool_category] <- rates[[paste0(n, "_category")]][pool_category]
    pool_model <- is.na(rates[[n]]) | rates[[n]] < min_n
    rates[[k]][pool_model] <- rates[[paste0(k, "_model")]][pool_model]
    rates[[n]][pool_model] <- rates[[paste0(n, "_model")]][pool_model]
    rates[[kind]] <- (rates[[k]] + 0.5) / (rates[[n]] + 1)   # Jeffreys: no rate of exactly 0 or 1
  }
  rates[c("model", "category", "group", "fp", "fa", "fp_k", "fp_n", "fa_k", "fa_n")]
}
