#' Plot what each model expects, before reading
#'
#' One row per category, ordered from the most to the least common. The black tick marks the
#' share of documents that actually contain the category. Each symbol is one model: the share of
#' documents it expects to contain the category, when asked about each document without its
#' text. A thin line joins the symbol to the tick, so its length shows how far the expectation is
#' off. A symbol to the right of the tick: the model expects the category more often than it
#' occurs. A symbol on a placebo row: the model agrees with questions rather than reading.
#'
#' Each model keeps its symbol in all figures of the package. The figures are black and white,
#' as most journals print.
#'
#' @param expectations Output of [compare_expectations()].
#' @param base_family Font family. Use the font of your manuscript, e.g. `"EB Garamond"`.
#' @param base_size Base font size in points.
#' @return A ggplot object. Requires the 'ggplot2' package.
#' @seealso [plot_categories()] and [plot_models()] for where these expectations lead to wrong
#'   answers.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   beliefs <- c(free_expression = 0.95, right_to_vote = 0.9, death_penalty_ban = 0.4)
#'   mock <- model_mock(constitution_rights, beliefs, label = "Model A")
#'   questions <- questions_without_text(toy_constitutions, constitution_rights)
#'   answers <- ask_models(questions, mock, tempfile(), quiet = TRUE)
#'   expectations <- compare_expectations(answers, toy_constitutions_coding, constitution_rights)
#'   plot_expectations(expectations)
#' }
#' @export
plot_expectations <- function(expectations, base_family = "", base_size = 10) {
  rlang::check_installed("ggplot2", "to draw the figure.")
  check_class(expectations, "absentia_expectations", "compare_expectations")
  data <- expectations$by_category
  data$label <- readable_category(data$category, data$placebo)
  shares <- dplyr::distinct(data, .data$label, .data$true_share)
  rows <- shares$label[order(shares$true_share)]
  ticks <- tibble::tibble(row = match(shares$label, rows), true_share = shares$true_share)
  data <- dodge_rows(data, rows)

  data$true_row <- data$true_share

  ggplot2::ggplot(data) +
    row_guides(rows) +
    ggplot2::geom_segment(
      ggplot2::aes(x = .data$true_share, xend = .data$expected_share, y = .data$row, yend = .data$row),
      colour = "grey70", linewidth = 0.3
    ) +
    ggplot2::geom_segment(
      data = ticks,
      ggplot2::aes(x = .data$true_share, xend = .data$true_share,
                   y = .data$row - 0.38, yend = .data$row + 0.38),
      linewidth = 0.7
    ) +
    model_points(x = "expected_share") +
    model_scales(data$model) +
    percent_axis("Share of documents (%)", 100) +
    rows_axis(rows) +
    ggplot2::labs(
      caption = paste0(
        "Tick: share of documents that contain the category. Symbols: share each model expects,\n",
        "from a short description of each document, without the text. The line shows the gap."
      )
    ) +
    theme_absentia(base_family, base_size)
}

#' Plot which model works best for each category
#'
#' One row per category; one symbol per model. The left panel shows how often a model says a
#' category is there, but the text lacks it (false presence); the right panel how often it says
#' the category is absent, but the text contains it (false absence). For each category, the
#' model furthest to the left in both panels works best.
#'
#' Categories are ordered from the most common (top) to the rarest. A model whose symbols move to
#' the right towards the common categories in the left panel fills in what is usual: it reports
#' absent categories as present where it expects them. Both panels use the same scale.
#'
#' @param removals Output of [test_removals()].
#' @param expectations Optional output of [compare_expectations()]. If given, categories are
#'   ordered by how common they really are; otherwise by how strongly the models expect them.
#' @param min_n Leave out results based on fewer answers than this.
#' @inheritParams plot_expectations
#' @return A ggplot object. Requires the 'ggplot2' package.
#' @seealso [plot_models()] for the overall comparison, [plot_expectations()] for what the models
#'   expect.
#' @export
plot_categories <- function(removals, expectations = NULL, min_n = 10, base_family = "",
                            base_size = 10) {
  rlang::check_installed("ggplot2", "to draw the figure.")
  check_class(removals, "absentia_removals", "test_removals")
  data <- error_rates_long(removals, min_n)
  data$label <- readable_category(data$category)
  commonness <- tapply(removals$by_category$expected_pct,
                       readable_category(removals$by_category$category), mean, na.rm = TRUE)
  if (!is.null(expectations)) {
    check_class(expectations, "absentia_expectations", "compare_expectations")
    shares <- dplyr::distinct(expectations$by_category, .data$category, .data$true_share)
    commonness <- stats::setNames(shares$true_share, readable_category(shares$category))
  }
  rows <- names(sort(commonness[names(commonness) %in% data$label]))
  data <- dodge_rows(data[data$label %in% rows, ], rows)

  ggplot2::ggplot(data) +
    row_guides(rows) +
    model_points(x = "value") +
    ggplot2::facet_wrap(ggplot2::vars(.data$panel), nrow = 1) +
    model_scales(data$model) +
    percent_axis("Wrong answers (%), the same scale in both panels", data$value) +
    rows_axis(rows) +
    ggplot2::labs(
      caption = if (is.null(expectations)) paste0("Categories from the one the models expect most (top) to the one they expect least. Results from fewer than ", min_n, " answers left out.\nFurther left is better.") else paste0("Categories from the most common (top) to the rarest. Results from fewer than ", min_n, " answers left out.\nFurther left is better.")
    ) +
    theme_absentia(base_family, base_size)
}

#' Plot which model to choose
#'
#' The overall comparison: one row per model, ordered from the fewest wrong answers (top) to the
#' most. Each circle is one category, placed at the share of wrong answers the model gives for it;
#' the vertical bar is the model's average over all categories. Further left is better in both
#' panels, which use the same scale.
#'
#' * Left, false presence: the model says a category is there, but the text lacks it. These are
#'   the errors that expectations produce.
#' * Right, false absence: the model says a category is absent, but the text contains it. A
#'   model could avoid the first error by saying no to everything; this panel shows whether it
#'   does.
#'
#' @param removals Output of [test_removals()].
#' @param min_n Leave out results based on fewer answers than this.
#' @inheritParams plot_expectations
#' @return A ggplot object. Requires the 'ggplot2' package.
#' @seealso [plot_categories()] for the comparison per category, [compare_models()] for a table.
#' @export
plot_models <- function(removals, min_n = 10, base_family = "", base_size = 10) {
  rlang::check_installed("ggplot2", "to draw the figure.")
  check_class(removals, "absentia_removals", "test_removals")
  errors <- error_rates_long(removals, min_n)
  average <- errors |>
    dplyr::group_by(.data$model, .data$panel) |>
    dplyr::summarise(value = mean(.data$value), .groups = "drop")
  ranking <- tapply(average$value, average$model, sum)
  model_rows <- names(sort(ranking, decreasing = TRUE))
  errors$row <- match(errors$model, model_rows)
  average$row <- match(average$model, model_rows)
  errors <- errors |>
    dplyr::group_by(.data$model, .data$panel) |>
    dplyr::mutate(row = .data$row + swarm_offsets(.data$value, step = 0.12, width = 2.5)) |>
    dplyr::ungroup()

  ggplot2::ggplot() +
    ggplot2::geom_hline(yintercept = seq_along(model_rows), colour = "grey92", linewidth = 0.3) +
    ggplot2::geom_point(
      data = errors, ggplot2::aes(x = .data$value, y = .data$row),
      shape = 16, size = 1.2, colour = "grey55"
    ) +
    ggplot2::geom_segment(
      data = average,
      ggplot2::aes(x = .data$value, xend = .data$value,
                   y = .data$row - 0.35, yend = .data$row + 0.35),
      linewidth = 1
    ) +
    ggplot2::facet_wrap(ggplot2::vars(.data$panel), nrow = 1) +
    percent_axis("Wrong answers (%), the same scale in both panels", errors$value) +
    ggplot2::scale_y_continuous(NULL, breaks = seq_along(model_rows), labels = model_rows,
                                limits = c(0.5, length(model_rows) + 0.5), expand = c(0, 0)) +
    ggplot2::labs(
      caption = paste0(
        "Grey dots: one per category. Bar: the model's average. Further left is better.\n",
        "Models from the fewest wrong answers (top) to the most."
      )
    ) +
    theme_absentia(base_family, base_size)
}

# The two panel titles, the same in every figure.
error_panels <- function() {
  c("False presence\nreports it, but the text lacks it",
    "False absence\nmisses it, but the text contains it")
}

# False presence and false absence per model and category, in one long table.
error_rates_long <- function(removals, min_n) {
  by_category <- removals$by_category
  panels <- error_panels()
  long <- dplyr::bind_rows(
    tibble::tibble(model = by_category$model, category = by_category$category,
                   panel = panels[1], value = by_category$false_presence_pct,
                   n = by_category$n_absent),
    tibble::tibble(model = by_category$model, category = by_category$category,
                   panel = panels[2], value = by_category$false_absence_pct,
                   n = by_category$n_present)
  )
  long <- long[!is.na(long$value) & long$n >= min_n, ]
  if (!nrow(long)) {
    cli::cli_abort(c("No result is based on at least {min_n} answers.", i = "Lower {.arg min_n}."))
  }
  long$panel <- factor(long$panel, levels = panels)
  long
}
