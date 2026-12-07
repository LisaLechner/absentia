#' Plot what the models expect against what the documents contain
#'
#' One row per category, ordered from the most to the least common. The vertical line marks the
#' share of documents that contain the category; each point is one model's expectation, from the
#' questions without text. Points to the right of the line: the model expects the category more
#' often than it occurs.
#'
#' @param expectations Output of [compare_expectations()].
#' @param base_family Font family. Use the font of your manuscript, e.g. `"EB Garamond"`.
#' @param base_size Base font size in points.
#' @return A ggplot object. Requires the 'ggplot2' package.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   beliefs <- c(free_expression = 0.95, right_to_vote = 0.9, death_penalty_ban = 0.4)
#'   mock <- model_mock(constitution_rights, beliefs)
#'   questions <- questions_without_text(toy_constitutions, constitution_rights)
#'   answers <- ask_models(questions, mock, tempfile(), quiet = TRUE)
#'   expectations <- compare_expectations(answers, toy_constitutions_coding, constitution_rights)
#'   plot_expectations(expectations)
#' }
#' @export
plot_expectations <- function(expectations, base_family = "", base_size = 10) {
  rlang::check_installed("ggplot2", "to draw the figure.")
  if (!inherits(expectations, "absentia_expectations")) {
    cli::cli_abort("{.arg expectations} must be the output of {.fn compare_expectations}.")
  }
  data <- expectations$by_category
  truth <- dplyr::distinct(data, .data$category, .data$true_share)
  order <- truth$category[order(truth$true_share)]
  data$category <- factor(data$category, levels = order)
  truth$category <- factor(truth$category, levels = order)
  n_models <- dplyr::n_distinct(data$model)

  ggplot2::ggplot(data, ggplot2::aes(y = .data$category)) +
    ggplot2::geom_segment(
      data = truth, ggplot2::aes(x = 0, xend = 100, yend = .data$category),
      colour = "grey90", linewidth = 0.3
    ) +
    ggplot2::geom_point(data = truth, ggplot2::aes(x = .data$true_share), shape = 124, size = 5) +
    ggplot2::geom_point(
      ggplot2::aes(x = .data$expected_share, colour = .data$model, shape = .data$model),
      size = 2.2
    ) +
    ggplot2::scale_x_continuous(
      "Share of documents with the category (%)", limits = c(0, 100),
      breaks = seq(0, 100, 25), expand = ggplot2::expansion(add = 2)
    ) +
    ggplot2::scale_colour_manual(NULL, values = absentia_colours(n_models)) +
    ggplot2::scale_shape_manual(NULL, values = c(16, 17, 15, 18, 1, 2)[seq_len(n_models)]) +
    ggplot2::labs(y = NULL, caption = paste(
      "Vertical line: share of documents with the category.",
      "Points: share each model expects, without the text."
    )) +
    theme_absentia(base_family, base_size)
}

#' Plot whether expectations change what the models report
#'
#' For each category that was removed, the share of answers that still report it: the open circle
#' for documents where the model had not expected the category, the filled circle for documents
#' where it had. A long line to the right means the model reports missing categories where it
#' expects them. All panels use the same scale.
#'
#' @param removals Output of [test_removals()].
#' @param min_n Leave out categories with fewer answers than this in either group.
#' @inheritParams plot_expectations
#' @return A ggplot object. Requires the 'ggplot2' package.
#' @export
plot_removals <- function(removals, min_n = 10, base_family = "", base_size = 10) {
  rlang::check_installed("ggplot2", "to draw the figure.")
  if (!inherits(removals, "absentia_removals")) {
    cli::cli_abort("{.arg removals} must be the output of {.fn test_removals}.")
  }
  data <- removals$by_category
  data <- data[data$n_expected >= min_n & data$n_not_expected >= min_n, ]
  if (!nrow(data)) {
    cli::cli_abort(c(
      "No category has at least {min_n} answers in both groups.",
      i = "Lower {.arg min_n}, or use more documents."
    ))
  }
  difference <- data$false_presence_expected - data$false_presence_not_expected
  order <- names(sort(tapply(difference, data$category, mean)))
  data$category <- factor(data$category, levels = order)

  ggplot2::ggplot(data, ggplot2::aes(y = .data$category)) +
    ggplot2::geom_segment(
      ggplot2::aes(x = .data$false_presence_not_expected, xend = .data$false_presence_expected,
                   yend = .data$category),
      colour = "grey60", linewidth = 0.4
    ) +
    ggplot2::geom_point(ggplot2::aes(x = .data$false_presence_not_expected),
                        shape = 21, fill = "white", size = 2.2) +
    ggplot2::geom_point(ggplot2::aes(x = .data$false_presence_expected), shape = 16, size = 2.2) +
    ggplot2::facet_wrap(ggplot2::vars(.data$model), nrow = 1) +
    ggplot2::scale_x_continuous(
      "Reports the removed category (%)", limits = c(0, 100), breaks = seq(0, 100, 25),
      expand = ggplot2::expansion(add = 2)
    ) +
    ggplot2::labs(y = NULL, caption = paste(
      "Open circle: the model had not expected the category. Filled: it had."
    )) +
    theme_absentia(base_family, base_size)
}

#' A quiet theme for the figures
#'
#' Minimal: no grid lines, a thin x axis, captions aligned left. Pass the font of your manuscript
#' so the figures match the text.
#' @inheritParams plot_expectations
#' @return A ggplot2 theme.
#' @export
theme_absentia <- function(base_family = "", base_size = 10) {
  rlang::check_installed("ggplot2")
  ggplot2::theme_minimal(base_size = base_size, base_family = base_family) +
    ggplot2::theme(
      panel.grid = ggplot2::element_blank(),
      axis.ticks.x = ggplot2::element_line(colour = "grey40", linewidth = 0.3),
      axis.line.x = ggplot2::element_line(colour = "grey40", linewidth = 0.3),
      axis.title.x = ggplot2::element_text(
        size = base_size * 0.9, colour = "grey30", margin = ggplot2::margin(t = 6)
      ),
      strip.text = ggplot2::element_text(size = base_size, hjust = 0),
      legend.position = "top",
      legend.justification = "left",
      plot.caption = ggplot2::element_text(hjust = 0, colour = "grey30", size = base_size * 0.85),
      plot.caption.position = "plot",
      panel.spacing = ggplot2::unit(1.2, "lines")
    )
}

absentia_colours <- function(n) {
  c("#1b1b1b", "#c0392b", "#2c6e9b", "#7a7a7a", "#d68910", "#6c3483")[seq_len(n)]
}
