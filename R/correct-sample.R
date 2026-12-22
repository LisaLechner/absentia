#' Correct a model's shares with a hand-coded random sample
#'
#' The last step of a check: code a random sample of your documents by hand, and use it to correct
#' the share of documents that the model says contain each category. The correction adds the
#' model's average error in the sample to its share in all documents:
#'
#' \deqn{\hat{p} = \bar{s}_{\mathrm{all}} + \overline{(t - s)}_{\mathrm{sample}}}
#'
#' where \eqn{s} is what the model says and \eqn{t} the hand coding. Both errors enter: false
#' presences pull the share up, false absences pull it down, and only their balance in the sample is
#' subtracted. The corrected share is unbiased whatever errors the model makes, as long as the sample
#' is random. Where the model errs rarely, its interval is much narrower than that of the sample
#' alone, because only the disagreements vary.
#'
#' Use it after [two_errors()] has shown which model to use. A model whose errors cancel in the
#' share can still be wrong about which documents contain a category: for analyses at the level of
#' documents, such as regressions, use design-based supervised learning (R package 'dsl') with the
#' same sample.
#'
#' @param coding The model's answers for all your documents, from [read_answers()] or
#'   [as_answers()]. Only answers with the text count. Several answers per document and category
#'   (both wordings, repetitions) are averaged.
#' @param sample_truth The hand coding of a random sample of these documents: a data frame with
#'   `doc`, `category` and `present` (`TRUE` or `FALSE`).
#' @param level Confidence level of the intervals.
#' @return A tibble with one row per model and category: `n_docs` (all documents coded by the
#'   model), `n_sample`, `model_pct` (the model's share, uncorrected), `sample_pct` (the share in
#'   the hand-coded sample alone), `corrected_pct`, each estimate with `_low` and `_high`, and the
#'   model's `false_presence_pct` and `false_absence_pct` in the sample. Intervals use the normal
#'   approximation with the finite-population correction.
#' @seealso [two_errors()] to choose the model first; [correct_shares()] to correct with the error
#'   rates of a removal test instead of a hand-coded sample.
#' @examples
#' reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
#'                     leak = 0.3, label = "Mock")
#' coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
#'                      reads, tempfile(fileext = ".jsonl"), quiet = TRUE)
#' set.seed(2)
#' sample_docs <- sample(toy_constitutions$id, 10)
#' hand <- toy_constitutions_coding[toy_constitutions_coding$doc %in% sample_docs, ]
#' correct_with_sample(coding, hand)
#' @export
correct_with_sample <- function(coding, sample_truth, level = 0.95) {
  check_table(coding, c("model", "doc", "condition", "category", "claims_present"), "coding")
  check_table(sample_truth, c("doc", "category", "present"), "sample_truth")
  if (!is.numeric(level) || length(level) != 1 || level <= 0 || level >= 1) {
    cli::cli_abort("{.arg level} must be a number between 0 and 1.")
  }
  truth <- tibble::as_tibble(sample_truth[, c("doc", "category", "present")])
  truth$doc <- as.character(truth$doc)
  truth$present <- as.logical(truth$present)
  if (anyNA(truth$present)) cli::cli_abort("{.field present} in {.arg sample_truth} must be {.val TRUE} or {.val FALSE}.")
  cells <- coding[coding$condition == "with_text" & !is.na(coding$claims_present), ] |>
    dplyr::group_by(.data$model, .data$doc, .data$category) |>
    dplyr::summarise(says = mean(.data$claims_present), .groups = "drop")
  if (!nrow(cells)) cli::cli_abort("{.arg coding} has no answers with the text ({.val with_text}).")
  matched <- dplyr::inner_join(cells, truth, by = c("doc", "category"))
  if (!nrow(matched)) {
    cli::cli_abort("No document in {.arg sample_truth} was coded by a model: check {.field doc} and {.field category}.")
  }
  z <- stats::qnorm(1 - (1 - level) / 2)
  everything <- cells |>
    dplyr::group_by(.data$model, .data$category) |>
    dplyr::summarise(n_docs = dplyr::n(), share = mean(.data$says), .groups = "drop")
  sampled <- matched |>
    dplyr::mutate(gap = .data$present - .data$says) |>
    dplyr::group_by(.data$model, .data$category) |>
    dplyr::summarise(
      n_sample = dplyr::n(), hand = mean(.data$present), sd_hand = stats::sd(.data$present),
      gap_mean = mean(.data$gap), sd_gap = stats::sd(.data$gap),
      false_presence_pct = if (any(!.data$present)) 100 * mean(.data$says[!.data$present]) else NA_real_,
      false_absence_pct = if (any(.data$present)) 100 * mean(1 - .data$says[.data$present]) else NA_real_,
      .groups = "drop"
    )
  clip <- function(x) pmin(100, pmax(0, 100 * x))
  out <- dplyr::inner_join(everything, sampled, by = c("model", "category"))
  fpc <- ifelse(out$n_docs > 1, sqrt(pmax(0, (out$n_docs - out$n_sample) / (out$n_docs - 1))), 0)
  se_hand <- out$sd_hand / sqrt(out$n_sample) * fpc
  se_corrected <- out$sd_gap / sqrt(out$n_sample) * fpc
  corrected <- out$share + out$gap_mean
  tibble::tibble(
    model = out$model, category = out$category, n_docs = out$n_docs, n_sample = out$n_sample,
    model_pct = 100 * out$share,
    sample_pct = 100 * out$hand, sample_low = clip(out$hand - z * se_hand), sample_high = clip(out$hand + z * se_hand),
    corrected_pct = clip(corrected), corrected_low = clip(corrected - z * se_corrected),
    corrected_high = clip(corrected + z * se_corrected),
    false_presence_pct = out$false_presence_pct, false_absence_pct = out$false_absence_pct
  )
}
