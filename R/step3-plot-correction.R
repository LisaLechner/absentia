#' Draw the model's shares next to the corrected ones
#'
#' One row per category, with a key above the panel. An open circle marks the share the model
#' reports, a filled circle the share corrected with the hand-coded sample, with its interval. The thin line between them is the
#' model's bias in this corpus. With `by` in [correct_with_sample()] and two groups, `show =
#' "difference"` draws the difference between the groups instead, against a line at zero: the
#' place where a model can report a trend that the texts do not contain.
#'
#' @param corrections The output of [correct_with_sample()], for one model. Where the true share is
#'   known (in simulations, or in a corpus coded in full), add it as a column `true_pct`: it is
#'   then marked by a vertical bar.
#' @param show `"shares"` for the share of documents with each category (one panel per group), or
#'   `"difference"` for the difference between two groups.
#' @inheritParams plot_expectations
#' @return A ggplot object.
#' @seealso [correct_with_sample()]
#' @export
#' @examplesIf requireNamespace("ggplot2", quietly = TRUE)
#' reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
#'                     leak = 0.3, label = "Mock")
#' coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
#'                      reads, tempfile(fileext = ".jsonl"), quiet = TRUE)
#' set.seed(2)
#' hand <- subset(toy_constitutions_coding, doc %in% sample(toy_constitutions$id, 10))
#' plot_correction(correct_with_sample(coding, hand))
plot_correction <- function(corrections, show = c("shares", "difference"), base_family = "", base_size = 10) {
  rlang::check_installed("ggplot2", "to draw the figure.")
  show <- match.arg(show)
  check_table(corrections, c("model", "category", "model_pct", "corrected_pct", "corrected_low", "corrected_high"),
              "corrections")
  if (length(unique(corrections$model)) > 1) {
    cli::cli_abort(c("{.fn plot_correction} draws one model at a time.",
                     i = "Pass {.code subset(corrections, model == \"...\")}."))
  }
  if (!"group" %in% names(corrections)) corrections$group <- ""
  is_diff <- grepl(" minus ", corrections$group, fixed = TRUE)
  if (show == "difference" && !any(is_diff)) {
    cli::cli_abort("No difference between groups: use {.arg by} with two groups in {.fn correct_with_sample}.")
  }
  d <- corrections[if (show == "difference") is_diff else !is_diff, ]
  d$label <- readable_category(d$category)
  rows <- unique(d$label[order(d$corrected_pct)])
  d$row <- match(d$label, rows)
  d$panel <- factor(d$group, levels = unique(d$group))
  if (show == "shares") {
    x_axis <- percent_axis("Per cent of documents with the category", c(d$model_pct, d$corrected_high))
    zero <- NULL
    what <- "share"
  } else {
    lim <- max(abs(c(d$model_pct, d$corrected_low, d$corrected_high)), 1, na.rm = TRUE)
    lim <- ceiling(lim / 10) * 10
    x_axis <- ggplot2::scale_x_continuous(paste0("Difference in percentage points (", d$group[1], ")"),
                                          limits = c(-lim, lim), breaks = pretty(c(-lim, lim), 6),
                                          expand = ggplot2::expansion(mult = 0.02))
    zero <- ggplot2::geom_vline(xintercept = 0, colour = "grey60", linewidth = 0.3)
    what <- "difference"
  }
  d$above <- d$row + 0.22
  moved <- d[abs(d$corrected_pct - d$model_pct) >= 0.5, ]
  truth <- if ("true_pct" %in% names(d)) d[!is.na(d$true_pct), ] else d[0, ]
  # one point layer, so that the key shows each mark once
  keys <- c(paste("reported by", d$model[1]), "corrected, with confidence interval", paste("true", what))
  marks <- dplyr::bind_rows(
    tibble::tibble(x = d$model_pct, row = d$row, panel = d$panel, mark = keys[1]),
    tibble::tibble(x = d$corrected_pct, row = d$row, panel = d$panel, mark = keys[2]),
    tibble::tibble(x = truth$true_pct, row = truth$row, panel = truth$panel, mark = rep(keys[3], nrow(truth))))
  marks$mark <- factor(marks$mark, levels = keys)
  ggplot2::ggplot(d, ggplot2::aes(y = .data$row)) +
    row_guides(rows) +
    zero +
    ggplot2::geom_segment(data = moved, ggplot2::aes(x = .data$model_pct, xend = .data$corrected_pct, y = .data$above, yend = .data$above),
                          colour = "grey55", linewidth = 0.35, na.rm = TRUE,
                          arrow = ggplot2::arrow(length = ggplot2::unit(1.6, "mm"), type = "open")) +
    ggplot2::geom_segment(ggplot2::aes(x = .data$corrected_low, xend = .data$corrected_high, yend = .data$row),
                          linewidth = 0.4, na.rm = TRUE) +
    ggplot2::geom_point(data = marks, ggplot2::aes(x = .data$x, shape = .data$mark, size = .data$mark, colour = .data$mark),
                        fill = "white", stroke = 0.6) +
    ggplot2::scale_shape_manual(NULL, values = stats::setNames(c(21, 16, 124), keys), breaks = keys[keys %in% marks$mark]) +
    ggplot2::scale_size_manual(NULL, values = stats::setNames(c(2.4, 2.4, 4.5), keys), breaks = keys[keys %in% marks$mark],
                               guide = ggplot2::guide_legend(override.aes = list(size = c(2.4, 2.4, 3.2)[keys %in% marks$mark]))) +
    ggplot2::scale_colour_manual(NULL, values = stats::setNames(c("black", "black", "grey35"), keys), breaks = keys[keys %in% marks$mark]) +
    (if (length(levels(d$panel)) > 1) ggplot2::facet_wrap(ggplot2::vars(.data$panel), nrow = 1)) +
    x_axis +
    rows_axis(rows) +
    ggplot2::labs(caption = paste0(
      "The grey arrow shows how far the hand-coded sample moves the model's ", what, ".",
      if (nrow(truth)) paste0("\nThe true ", what, " is known here only because the data are simulated.") else "")) +
    theme_absentia(base_family, base_size) +
    ggplot2::theme(legend.text = ggplot2::element_text(size = base_size * 0.9),
                   legend.box.spacing = ggplot2::unit(10, "pt"),
                   legend.key.width = ggplot2::unit(10, "pt"))
}
