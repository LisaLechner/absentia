#' The two errors of a model, with intervals
#'
#' A model can err in two ways: it can report a category that a text lacks (a false presence, or
#' false positive) or miss one that the text contains (a false absence, or false negative). The two
#' errors come from different features of a text and need different checks, so `two_errors()`
#' reports them separately, together with two numbers from signal detection theory:
#'
#' * **discrimination** (\eqn{d'}): how well the model tells present from absent, whatever it
#'   leans to. This is not the same as recall, which machine learning calls sensitivity.
#' * **threshold** (\eqn{c}): where the model puts the bar for "present". Below 0, it leans
#'   towards presence and makes more false presences; above 0, towards absence.
#'
#' Two models with the same accuracy or kappa can lean in opposite directions. Choose the model by
#' the error that would hurt your research question more: false presences inflate the spread of a
#' category, false absences hide it. A change of the prompt that lowers one error but raises the
#' other shifts the threshold without improving discrimination.
#'
#' @param answers Output of [read_answers()] or [as_answers()]. Only answers to questions with
#'   text are used.
#' @param truth Which categories each text contains: [near_absence_truth()], [removal_truth()] or
#'   a hand coding with the columns `doc`, `category` and `present` (and `version`, if the
#'   answers concern edited copies).
#' @param by `NULL` for one row per model, or `"category"` for one row per model and category.
#' @param draws Number of bootstrap draws of documents for the 95% intervals.
#' @param seed Random seed for the draws. The random seed of your session stays unchanged.
#' @return A tibble with one row per model (and category): `n_docs`, `n_absent`, `n_present`,
#'   `false_presence_pct`, `false_absence_pct`, `discrimination`, `threshold`, each with `_low` and
#'   `_high` for the 95% interval. With a truth that has no present categories (a near-absence
#'   test), only false presences are given.
#' @seealso [plot_two_errors()] to draw the result, [make_near_absence_test()] for a test without
#'   hand coding, [correct_shares()] to correct estimates with both rates.
#' @examples
#' mock <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5), leak = 0.6)
#' test <- make_near_absence_test(toy_constitutions, constitution_rights)
#' answers <- ask_models(questions_with_text(test, constitution_rights, "a constitution"),
#'                       mock, tempfile(), quiet = TRUE)
#' two_errors(answers, near_absence_truth(test), draws = 200)
#' @export
two_errors <- function(answers, truth, by = NULL, draws = 1000, seed = 1) {
  check_table(answers, c("model", "doc", "condition", "category", "claims_present"), "answers")
  check_table(truth, c("doc", "category", "present"), "truth")
  if (!is.null(by) && !identical(by, "category")) cli::cli_abort("{.arg by} must be {.code NULL} or {.val category}.")
  check_whole_number(draws, "draws", min = 50)
  truth <- tibble::as_tibble(truth)
  truth$doc <- as.character(truth$doc)
  truth$present <- as.logical(truth$present)
  with_text <- answers[answers$condition == "with_text" & !is.na(answers$claims_present), ]
  keys <- intersect(c("doc", "version", "category"), intersect(names(with_text), names(truth)))
  scored <- dplyr::inner_join(with_text, truth[, unique(c(keys, "present"))], by = keys)
  if (!nrow(scored)) cli::cli_abort("No answers with text match {.arg truth}: check {.field doc}, {.field version} and {.field category}.")
  groups <- c("model", by)
  withr::local_seed(seed)  # restores the random seed of the session on exit
  scored |>
    dplyr::group_by(dplyr::across(dplyr::all_of(groups))) |>
    dplyr::group_modify(function(d, k) error_row(d$claims_present, d$present, d$doc, draws)) |>
    dplyr::ungroup()
}

# One row: estimates and bootstrap intervals, resampling whole documents.
error_row <- function(y, t, doc, draws) {
  rows <- split(seq_along(y), doc)
  est <- sdt_rates(y, t)
  boot <- replicate(draws, {
    i <- unlist(rows[sample.int(length(rows), replace = TRUE)], use.names = FALSE)
    sdt_rates(y[i], t[i])
  })
  q <- apply(boot, 1, stats::quantile, c(.025, .975), na.rm = TRUE)
  out <- tibble::tibble(n_docs = length(rows), n_absent = sum(!t), n_present = sum(t))
  for (m in names(est)) {
    out[[m]] <- unname(est[m])
    out[[paste0(m, "_low")]] <- unname(q[1, m])
    out[[paste0(m, "_high")]] <- unname(q[2, m])
  }
  out
}

# Rates in per cent; discrimination d' = z(hits) - z(false alarms); threshold c = -(z(hits) + z(false
# alarms)) / 2, with half a count added so that rates of 0 or 1 stay finite. NA where a rate is
# undefined (no present or no absent cases).
sdt_rates <- function(y, t) {
  y <- as.logical(y)
  fp <- if (any(!t)) mean(y[!t]) else NA_real_
  fa <- if (any(t)) 1 - mean(y[t]) else NA_real_
  if (is.na(fp) || is.na(fa)) {
    return(c(false_presence_pct = 100 * fp, false_absence_pct = 100 * fa, discrimination = NA_real_, threshold = NA_real_))
  }
  h <- (sum(y[t]) + .5) / (sum(t) + 1)
  f <- (sum(y[!t]) + .5) / (sum(!t) + 1)
  c(false_presence_pct = 100 * fp, false_absence_pct = 100 * fa,
    discrimination = stats::qnorm(h) - stats::qnorm(f), threshold = -(stats::qnorm(h) + stats::qnorm(f)) / 2)
}

#' Plot the two errors of each model
#'
#' One row per model: false presences (filled) and false absences (open) on one scale, each with
#' its 95% interval, joined by a grey bar whose length shows how far the model leans to one side.
#' With `by = "category"`, one row per category and one symbol per model, in two panels on the same
#' scale. A model far to the left on both errors works best. A model with a long grey bar leans in
#' one direction: choose it only if the error it avoids is the one that would hurt your research
#' question more.
#'
#' @param errors Output of [two_errors()], with `by = NULL` or `by = "category"`.
#' @inheritParams plot_expectations
#' @return A ggplot object. Requires the 'ggplot2' package.
#' @seealso [two_errors()].
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   lean <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
#'                      leak = 0.6, label = "Leans to yes")
#'   reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
#'                       leak = 0.05, label = "Reads the text")
#'   questions <- questions_with_text(toy_constitutions, constitution_rights, "a constitution")
#'   answers <- ask_models(questions, list(lean, reads), tempfile(), quiet = TRUE)
#'   plot_two_errors(two_errors(answers, toy_constitutions_coding, draws = 200))
#' }
#' @export
plot_two_errors <- function(errors, base_family = "", base_size = 10) {
  rlang::check_installed("ggplot2", "to draw the figure.")
  check_table(errors, c("model", "false_presence_pct", "false_absence_pct"), "errors")
  if ("category" %in% names(errors)) return(plot_two_errors_by_category(errors, base_family, base_size))
  long <- two_errors_long(errors)
  total <- tapply(long$value, long$model, sum)
  rows <- names(sort(total, decreasing = TRUE))
  long$row <- match(long$model, rows)
  bars <- tibble::tibble(row = match(errors$model, rows), fp = errors$false_presence_pct,
                         fa = errors$false_absence_pct)
  widest <- bars$row[which.max(abs(bars$fp - bars$fa))]
  top <- long[long$row == widest, ]
  top$text <- ifelse(top$error == "fp", "false presence", "false absence")
  # The two symbols are named once, above the model whose two errors lie furthest apart; if even
  # these are close, the axis title names them.
  upper <- max(c(long$high, long$value), na.rm = TRUE)
  if (nrow(top) < 2 || abs(diff(top$value)) < 0.25 * upper) top <- top[0, ]
  ggplot2::ggplot(long, ggplot2::aes(x = .data$value, y = .data$row)) +
    row_guides(rows) +
    ggplot2::geom_segment(data = bars, ggplot2::aes(x = .data$fa, xend = .data$fp, y = .data$row, yend = .data$row),
                          inherit.aes = FALSE, colour = "grey85", linewidth = 2, na.rm = TRUE) +
    ggplot2::geom_segment(ggplot2::aes(x = .data$low, xend = .data$high, yend = .data$row),
                          linewidth = 0.4, na.rm = TRUE) +
    ggplot2::geom_point(ggplot2::aes(shape = .data$error), size = 2.4, fill = "white", stroke = 0.6) +
    ggplot2::geom_text(data = top, ggplot2::aes(x = .data$value, label = .data$text), vjust = -1.3,
                       size = base_size * 0.9 / ggplot2::.pt, family = base_family) +
    ggplot2::scale_shape_manual(values = c(fp = 16, fa = 21), guide = "none") +
    percent_axis("Per cent: absent cases reported (filled) and present cases missed (open)",
                 c(long$high, long$value)) +
    ggplot2::scale_y_continuous(NULL, breaks = seq_along(rows), labels = rows,
                                limits = c(0.5, length(rows) + if (any(top$row == length(rows))) 0.85 else 0.5),
                                expand = c(0, 0)) +
    ggplot2::coord_cartesian(clip = "off") +
    ggplot2::labs(caption = paste0(
      "The grey bar joins a model's two errors: the longer it is, the more the model leans to one side.\n",
      "Thin lines: 95% intervals from bootstrap draws of documents. Further left is better.")) +
    theme_absentia(base_family, base_size)
}

# The two errors in one long table, with their intervals.
two_errors_long <- function(errors) {
  keep <- intersect(c("model", "category"), names(errors))
  piece <- function(prefix, error) {
    tibble::tibble(errors[, keep], error = error, value = errors[[prefix]],
                   low = errors[[paste0(prefix, "_low")]], high = errors[[paste0(prefix, "_high")]])
  }
  long <- dplyr::bind_rows(piece("false_presence_pct", "fp"), piece("false_absence_pct", "fa"))
  long$model <- as.character(long$model)
  long[!is.na(long$value), ]
}

# With `by = "category"`: one row per category, one symbol per model, the two errors in two panels.
plot_two_errors_by_category <- function(errors, base_family, base_size) {
  long <- two_errors_long(errors)
  long$panel <- factor(error_panels()[match(long$error, c("fp", "fa"))], levels = error_panels())
  long$label <- readable_category(long$category)
  rows <- rev(sort(unique(long$label)))
  long <- dodge_rows(long, rows)
  ggplot2::ggplot(long) +
    row_guides(rows) +
    ggplot2::geom_segment(ggplot2::aes(x = .data$low, xend = .data$high, y = .data$row, yend = .data$row),
                          linewidth = 0.4, colour = "grey45", na.rm = TRUE) +
    model_points(x = "value") +
    model_scales(long$model) +
    ggplot2::facet_wrap(ggplot2::vars(.data$panel), nrow = 1) +
    percent_axis("Per cent of absent (left) or present (right) cases, the same scale in both panels",
                 c(long$high, long$value)) +
    rows_axis(rows) +
    ggplot2::labs(caption = "Lines: 95% intervals from bootstrap draws of documents. Further left is better.") +
    theme_absentia(base_family, base_size)
}
