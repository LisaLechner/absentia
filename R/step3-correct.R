#' Correct a model's shares with a hand-coded random sample
#'
#' The last step of a check: code a random sample of your documents by hand, and use it to correct
#' the share of documents that the model says contain each category. Two estimators are available,
#' both unbiased whatever errors the model makes, as long as the sample is a simple random sample
#' of the coded documents:
#'
#' * `split = "answer"`, the default (post-stratification on the model's answer; Tenenbein 1970),
#'   takes, among the sampled documents the model calls present, the share that is really present,
#'   and the same among those it calls absent, and weights the two by how many documents of the
#'   corpus the model puts in each. It needs no estimate of the two error rates and is usually more
#'   precise when the model errs more often in one direction. A sample stratified on the model's
#'   answer is also valid with it, because the corpus counts of each answer are known. It needs
#'   sampled documents of both answers; where one is missing, the row falls back to the difference
#'   estimator (column `method`).
#' * `split = "none"` (the difference estimator) adds the model's average error in the sample to its
#'   share in all documents: \deqn{\hat{p} = \bar{s}_{\mathrm{all}} + \overline{(t - s)}_{\mathrm{sample}}}
#'   where \eqn{s} is what the model says and \eqn{t} the hand coding. False presences pull the
#'   share up, false absences pull it down, and only their balance in the sample is subtracted.
#'
#' To compare groups (eras, regions, types of agreement), pass `by`: each group is corrected on its
#' own, because a model's errors can differ between groups, and pooled corrections then create or
#' hide differences. With two groups, a further row gives the difference between them (the second
#' group minus the first, in the order of the factor levels of `group`, or of first appearance). The sample
#' must contain documents from every group; a sample stratified by group is fine.
#'
#' A corrected share is about the whole corpus. Which documents contain a category is still the
#' model's guess: for analyses at the level of documents, such as regressions, use design-based
#' supervised learning (R package 'dsl') with the same sample.
#'
#' @param coding The model's answers for all your documents, from [read_answers()] or
#'   [as_answers()]. Only answers with the text count; several answers per document and category
#'   (both wordings, repetitions) are averaged. Edited test copies (`version`) must be removed first.
#' @param truth The hand coding of a random sample of these documents: a data frame with `doc`,
#'   `category` and `present` (`TRUE` or `FALSE`).
#' @param by `NULL`, or a data frame with `doc` and `group` that assigns every coded document to a
#'   group: the correction is then made within each group.
#' @param split `"answer"` (default) for post-stratification on the model's answer, `"none"` for
#'   the difference estimator (a document counts as called present where at least half of its answers say so).
#' @param level Confidence level of the intervals.
#' @return A tibble with one row per model and category (and group): `n_docs` (documents coded by
#'   the model), `n_sample`, `n_disagree` (sampled documents where model and hand coding disagree),
#'   `model_pct` (the model's share, uncorrected), `sample_pct` (the share in the hand-coded sample
#'   alone), `corrected_pct`, each estimate with `_low` and `_high`, `corrected_se` (percentage
#'   points), the model's `false_presence_pct` and `false_absence_pct` in the sample, and `method`.
#'   With two groups, rows whose `group` reads "B minus A" give the difference of the corrected
#'   shares, with its interval.
#'
#' @section Intervals:
#' Intervals are for the share in the coded corpus, with the finite-population correction (a sample
#' of all documents has no sampling error) and the t distribution. A sample in which the model never
#' disagrees with the hand coding would give an interval of width zero, although a larger sample
#' could contain disagreements; this happens easily for rare categories. The standard error is
#' therefore never smaller than that of an Agresti-Coull estimate of the share of disagreements (for
#' `split = "answer"`: of the share present within each answer). The interval of the sample alone
#' is a Wilson interval. In simulations with 20 to 100 hand-coded documents (`data-raw/coverage.R`),
#' the intervals contain the true share in at least 93 per cent of samples in every setting. They
#' are not always narrower than those of the sample alone: 50 documents cannot rule out that a
#' model disagrees with the hand coding in about 5 per cent of documents, so for categories in fewer
#' than about 5 per cent of documents the corrected interval can be wider than that of the sample
#' alone (up to about twice as wide for the difference estimator). The point estimate
#' `corrected_pct` is not cut at 0 or 100, so that it stays unbiased; only the interval bounds are.
#' @references
#' Agresti, A., and Coull, B. A. (1998). Approximate is better than "exact" for interval estimation
#' of binomial proportions. The American Statistician, 52(2), 119-126.
#'
#' Tenenbein, A. (1970). A double sampling scheme for estimating from binomial data with
#' misclassifications. Journal of the American Statistical Association, 65(331), 1350-1361.
#'
#' Wilson, E. B. (1927). Probable inference, the law of succession, and statistical inference.
#' Journal of the American Statistical Association, 22(158), 209-212.
#' @seealso [two_errors()] and [compare_errors()] to choose the model first; [correct_coding()]
#'   for the probability that each document contains a category.
#' @examples
#' reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
#'                     leak = 0.3, label = "Mock")
#' coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
#'                      reads, tempfile(fileext = ".jsonl"), quiet = TRUE)
#' set.seed(2)
#' sample_docs <- sample(toy_constitutions$id, 10)
#' hand <- toy_constitutions_coding[toy_constitutions_coding$doc %in% sample_docs, ]
#' correct_with_sample(coding, hand)
#' correct_with_sample(coding, hand, split = "answer")
#'
#' # within two groups of documents, with the difference between them
#' groups <- data.frame(doc = toy_constitutions$id,
#'                      group = ifelse(seq_along(toy_constitutions$id) <= 10, "early", "late"))
#' correct_with_sample(coding, hand, by = groups)
#' @export
correct_with_sample <- function(coding, truth, by = NULL, split = c("answer", "none"), level = 0.95) {
  split <- match.arg(split)
  check_level(level)
  cells <- cells_with_text(coding)
  truth <- check_truth(truth)
  cells$group <- "all"
  if (!is.null(by)) {
    check_table(by, c("doc", "group"), "by")
    groups <- stats::setNames(as.character(by$group), as.character(by$doc))
    cells$group <- unname(groups[cells$doc])
    if (anyNA(cells$group)) {
      cli::cli_inform("{sum(is.na(cells$group))} coded document-categor{?y/ies} without a group in {.arg by} left out.")
      cells <- cells[!is.na(cells$group), ]
    }
  }
  matched <- dplyr::inner_join(cells, truth, by = c("doc", "category"))
  if (!nrow(matched)) {
    cli::cli_abort("No document in {.arg truth} was coded by a model: check {.field doc} and {.field category}.")
  }
  rows <- split(seq_len(nrow(cells)), list(cells$model, cells$category, cells$group), drop = TRUE)
  out <- dplyr::bind_rows(lapply(rows, function(i) {
    all <- cells[i, ]
    s <- matched[matched$model == all$model[1] & matched$category == all$category[1] &
                   matched$group == all$group[1], ]
    if (!nrow(s)) return(NULL)
    one_correction(all$says, s$says, s$present, split, level) |>
      dplyr::mutate(model = all$model[1], category = all$category[1], group = all$group[1], .before = 1)
  }))
  missing <- dplyr::anti_join(dplyr::distinct(cells, .data$model, .data$category, .data$group), out,
                              by = c("model", "category", "group"))
  if (nrow(missing)) {
    cli::cli_inform("No sampled document for {nrow(missing)} model-category-group combination{?s}: left out.")
  }
  if (is.null(by)) return(dplyr::arrange(dplyr::select(out, -"group"), .data$model, .data$category))
  # groups in the order of the factor levels of `by$group`, or of their first appearance in `by`
  levels_by <- if (is.factor(by$group)) levels(by$group) else unique(as.character(by$group))
  levels_by <- levels_by[levels_by %in% out$group]
  if (length(levels_by) == 2) out <- dplyr::bind_rows(out, group_difference(out, levels_by, level))
  dplyr::arrange(out, .data$model, .data$category, factor(.data$group, unique(c(levels_by, out$group))))
}

#' The probability that each document contains a category, from a hand-coded sample
#'
#' For each model, category and answer of the model, the share of sampled documents that really
#' contain the category (with half a document added to each count, so that no probability is
#' exactly 0 or 1). Documents in the sample get their hand coding. Use the probabilities as weights,
#' or to see which documents most need reading. For regressions, prefer design-based supervised
#' learning (R package 'dsl'), which also accounts for the uncertainty of these probabilities.
#'
#' @inheritParams correct_with_sample
#' @return A tibble with one row per model, document and category: `claims_present` (the model's
#'   answer: present where at least half of its answers say so), `prob_present`, and `hand_coded`.
#' @seealso [correct_with_sample()] for the corrected shares.
#' @examples
#' reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
#'                     leak = 0.3, label = "Mock")
#' coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
#'                      reads, tempfile(fileext = ".jsonl"), quiet = TRUE)
#' hand <- toy_constitutions_coding[toy_constitutions_coding$doc %in% toy_constitutions$id[1:10], ]
#' head(correct_coding(coding, hand))
#' @export
correct_coding <- function(coding, truth) {
  cells <- cells_with_text(coding)
  truth <- check_truth(truth)
  cells$claims_present <- cells$says >= 0.5
  matched <- dplyr::inner_join(cells, truth, by = c("doc", "category"))
  if (!nrow(matched)) {
    cli::cli_abort("No document in {.arg truth} was coded by a model: check {.field doc} and {.field category}.")
  }
  pv <- matched |>
    dplyr::group_by(.data$model, .data$category, .data$claims_present) |>
    dplyr::summarise(prob = (sum(.data$present) + 0.5) / (dplyr::n() + 1), .groups = "drop")
  out <- dplyr::left_join(cells, pv, by = c("model", "category", "claims_present"))
  # an answer the sample never saw: half a document either way
  out$prob[is.na(out$prob)] <- 0.5
  hand <- dplyr::left_join(out[c("doc", "category")], truth, by = c("doc", "category"))$present
  out$hand_coded <- !is.na(hand)
  out$prob_present <- ifelse(out$hand_coded, as.numeric(hand), out$prob)
  tibble::as_tibble(out[c("model", "doc", "category", "claims_present", "prob_present", "hand_coded")])
}

# ---- Internals -----------------------------------------------------------------------------------

check_level <- function(level) {
  if (!is.numeric(level) || length(level) != 1 || is.na(level) || level <= 0 || level >= 1) {
    cli::cli_abort("{.arg level} must be a number between 0 and 1.", call = rlang::caller_env())
  }
}

check_truth <- function(truth) {
  check_table(truth, c("doc", "category", "present"), "truth")
  out <- tibble::as_tibble(truth[, c("doc", "category", "present")])
  out$doc <- as.character(out$doc)
  out$present <- as.logical(out$present)
  if (anyNA(out$present)) {
    cli::cli_abort("{.field present} in {.arg truth} must be {.val TRUE} or {.val FALSE}.", call = rlang::caller_env())
  }
  dplyr::distinct(out)
}

# One row per model, document and category: the mean answer with the text. Edited test copies of a
# document would be averaged with the original, so they are refused.
cells_with_text <- function(coding) {
  check_table(coding, c("model", "doc", "condition", "category", "claims_present"), "coding")
  with_text <- coding[coding$condition == "with_text" & !is.na(coding$claims_present), ]
  if (!nrow(with_text)) {
    cli::cli_abort("{.arg coding} has no answers with the text ({.val with_text}).", call = rlang::caller_env())
  }
  if ("version" %in% names(with_text) && any(!is.na(with_text$version))) {
    versions <- with_text[!is.na(with_text$version), ] |>
      dplyr::distinct(.data$model, .data$doc, .data$category, .data$version) |>
      dplyr::count(.data$model, .data$doc, .data$category)
    if (any(versions$n > 1)) {
      cli::cli_abort(c(
        "{.arg coding} has several versions of the same document (edited test copies).",
        i = "Keep only the original documents, e.g. {.code coding[coding$version %in% c(NA, \"original\"), ]}."
      ), call = rlang::caller_env())
    }
  }
  with_text |>
    dplyr::group_by(.data$model, .data$doc, .data$category) |>
    dplyr::summarise(says = mean(.data$claims_present), .groups = "drop")
}

# The correction for one model, category and group. all_says: the model's answers in all documents;
# says, present: in the sampled documents.
one_correction <- function(all_says, says, present, split, level) {
  z <- stats::qnorm(1 - (1 - level) / 2)
  big_n <- length(all_says)
  n <- length(says)
  fpc <- function(k, total) if (total > 1) sqrt(max(0, (total - k) / (total - 1))) else 0
  ac_se <- function(k, m) { p <- (k + z^2 / 2) / (m + z^2); sqrt(p * (1 - p) / (m + z^2)) }
  sd0 <- function(x) if (length(x) > 1) stats::sd(x) else 0
  gap <- present - says
  method <- split
  if (split == "answer") {
    answer_all <- all_says >= 0.5
    answer <- says >= 0.5
    if (any(answer_all) && !any(answer) || any(!answer_all) && !any(!answer)) method <- "none"
  }
  if (method == "none") {
    corrected <- mean(all_says) + mean(gap)
    se <- max(sd0(gap) / sqrt(n), ac_se(sum(gap != 0), n)) * fpc(n, big_n)
  } else {
    parts <- vapply(c(TRUE, FALSE), function(a) {
      big_k <- sum(answer_all == a)
      if (!big_k) return(c(0, 0))
      t_a <- present[answer == a]
      w <- big_k / big_n
      se_a <- max(sd0(t_a) / sqrt(length(t_a)), ac_se(sum(t_a), length(t_a))) * fpc(length(t_a), big_k)
      c(w * mean(t_a), (w * se_a)^2)
    }, numeric(2))
    corrected <- sum(parts[1, ])
    se <- sqrt(sum(parts[2, ]))
  }
  t <- stats::qt(1 - (1 - level) / 2, max(n - 1, 1))
  h <- mean(present)
  w_centre <- (h + z^2 / (2 * n)) / (1 + z^2 / n)
  w_half <- z / (1 + z^2 / n) * sqrt(h * (1 - h) / n + z^2 / (4 * n^2)) * fpc(n, big_n)
  centre <- h + (w_centre - h) * fpc(n, big_n)
  clip <- function(x) pmin(100, pmax(0, 100 * x))
  tibble::tibble(
    n_docs = big_n, n_sample = n, n_disagree = sum(gap != 0),
    model_pct = 100 * mean(all_says),
    sample_pct = 100 * h, sample_low = clip(centre - w_half), sample_high = clip(centre + w_half),
    corrected_pct = 100 * corrected, corrected_low = clip(corrected - t * se), corrected_high = clip(corrected + t * se),
    corrected_se = 100 * se,
    false_presence_pct = if (any(!present)) 100 * mean(says[!present]) else NA_real_,
    false_absence_pct = if (any(present)) 100 * mean(1 - says[present]) else NA_real_,
    method = if (method == "answer") "post-stratified on the answer" else "difference"
  )
}

# The difference between two groups' corrected shares (second minus first), with its interval (bounds clipped at -100 and 100;
# the estimate itself is not clipped, so that it stays unbiased).
group_difference <- function(out, levels_by, level) {
  a <- out[out$group == levels_by[1], ]
  b <- out[out$group == levels_by[2], ]
  both <- dplyr::inner_join(a, b, by = c("model", "category"), suffix = c("_a", "_b"))
  if (!nrow(both)) return(NULL)
  se <- sqrt(both$corrected_se_a^2 + both$corrected_se_b^2)
  t <- stats::qt(1 - (1 - level) / 2, pmax(pmin(both$n_sample_a, both$n_sample_b) - 1, 1))
  d <- both$corrected_pct_b - both$corrected_pct_a
  tibble::tibble(
    model = both$model, category = both$category, group = paste(levels_by[2], "minus", levels_by[1]),
    n_docs = both$n_docs_a + both$n_docs_b, n_sample = both$n_sample_a + both$n_sample_b,
    n_disagree = both$n_disagree_a + both$n_disagree_b,
    model_pct = both$model_pct_b - both$model_pct_a, sample_pct = both$sample_pct_b - both$sample_pct_a,
    corrected_pct = d, corrected_low = pmax(-100, d - t * se), corrected_high = pmin(100, d + t * se), corrected_se = se,
    method = both$method_b
  )
}
