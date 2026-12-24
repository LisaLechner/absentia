# Shared look of all figures: the theme, model shapes, rows and axes.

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
      axis.text = ggplot2::element_text(colour = "black"),
      axis.ticks.x = ggplot2::element_line(colour = "grey40", linewidth = 0.3),
      axis.line.x = ggplot2::element_line(colour = "grey40", linewidth = 0.3),
      axis.title.x = ggplot2::element_text(
        size = base_size * 0.9, colour = "grey30", margin = ggplot2::margin(t = 6)
      ),
      strip.text = ggplot2::element_text(size = base_size, hjust = 0, lineheight = 1.1),
      plot.title = ggplot2::element_text(size = base_size * 1.1, hjust = 0),
      plot.title.position = "plot",
      plot.margin = ggplot2::margin(5.5, 14, 5.5, 5.5),
      legend.position = "top",
      legend.justification = "left",
      legend.text = ggplot2::element_text(size = base_size),
      legend.margin = ggplot2::margin(0, 0, 0, 0),
      legend.box.spacing = ggplot2::unit(2, "pt"),
      plot.caption = ggplot2::element_text(hjust = 0, colour = "grey30", size = base_size * 0.85),
      plot.caption.position = "plot",
      panel.spacing = ggplot2::unit(1.2, "lines")
    )
}

# ---- Shared pieces of the figures ----------------------------------------------------------------

# Each model gets the same symbol in every figure, in black and white: models are taken in
# alphabetical order, so the mapping does not depend on which figure is drawn.
model_scales <- function(models) {
  models <- sort(unique(as.character(models)))
  shapes <- c(17, 2, 15, 0, 18, 5)   # filled and open triangle, square, diamond: circles are kept for the two errors
  if (length(models) > length(shapes)) {
    cli::cli_abort("The figures show at most {length(shapes)} models at a time.")
  }
  list(
    ggplot2::scale_colour_manual(
      NULL, values = stats::setNames(rep("black", length(models)), models), breaks = models
    ),
    ggplot2::scale_shape_manual(NULL, values = stats::setNames(shapes[seq_along(models)], models),
                                breaks = models)
  )
}

# Vertical offsets for a beeswarm: points closer than `width` on the x axis are stacked
# alternately above and below the row, in steps of `step`.
swarm_offsets <- function(x, step, width) {
  offsets <- numeric(length(x))
  placed <- integer()
  for (i in order(x)) {
    candidates <- step * c(0, rbind(seq_len(5), -seq_len(5)))
    neighbours <- placed[abs(x[placed] - x[i]) < width]
    free <- candidates[!candidates %in% round(offsets[neighbours], 6)]
    offsets[i] <- if (length(free)) free[1] else 0
    placed <- c(placed, i)
  }
  offsets
}

# One row per category, models side by side within the row (so equal values do not hide each other).
dodge_rows <- function(data, rows) {
  models <- sort(unique(as.character(data$model)))
  offset <- if (length(models) > 1) seq(0.15, -0.15, length.out = length(models)) else 0   # tight within a row, a clear gap between rows
  data$row <- match(data$label, rows) + offset[match(as.character(data$model), models)]
  data
}

model_points <- function(x) {
  ggplot2::geom_point(
    ggplot2::aes(x = .data[[x]], y = .data$row, colour = .data$model, shape = .data$model),
    size = 2.2, stroke = 0.6
  )
}

row_guides <- function(rows) {
  ggplot2::geom_hline(yintercept = seq_along(rows), colour = "grey92", linewidth = 0.3)
}

rows_axis <- function(rows) {
  ggplot2::scale_y_continuous(NULL, breaks = seq_along(rows), labels = rows,
                              limits = c(0.5, length(rows) + 0.5), expand = c(0, 0))
}

# From 0 to the largest value, rounded up (to 100 at most); both panels of a figure share it.
percent_axis <- function(title, values) {
  upper <- max(c(values, 1), na.rm = TRUE)
  step <- if (upper > 50) 25 else 10
  upper <- min(100, ceiling(upper / step) * step)
  ggplot2::scale_x_continuous(title, limits = c(0, upper), breaks = seq(0, upper, step),
                              expand = ggplot2::expansion(mult = 0.02))
}

check_class <- function(x, class, made_by) {
  if (!inherits(x, class)) {
    cli::cli_abort("{.arg {deparse(substitute(x))}} must be the output of {.fn {made_by}}.")
  }
}

# "free_press" -> "Free press"; placebos are marked.
readable_category <- function(category, placebo = FALSE) {
  label <- gsub("_", " ", category)
  label <- paste0(toupper(substr(label, 1, 1)), substr(label, 2, nchar(label)))
  placebo <- rep_len(placebo, length(label))
  ifelse(placebo, paste(label, "(placebo)"), label)
}
