#' Plot what the models expect against the truth
#'
#' One row per provision, ordered by its true share. The vertical tick is the true share of
#' documents that contain the provision; each dot is one model's expectation without text. Dots to the
#' right of the tick: the model expects the provision more often than it occurs.
#'
#' @param profile Output of [presumption_profile()].
#' @param base_family Font family (use the font of your document, e.g. "EB Garamond").
#' @param base_size Base font size.
#' @return A ggplot object; requires the 'ggplot2' package.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   priors <- setNames(desta_core_shares$share / 100, desta_core_shares$provision)
#'   m <- model_mock(desta_core, priors)
#'   ans <- ask_models(expectation_items(toy_agreements, desta_core), m, tempfile(), quiet = TRUE)
#'   plot_presumptions(presumption_profile(ans, desta_core_shares, desta_core))
#' }
#' @export
plot_presumptions <- function(profile, base_family = "", base_size = 10) {
  rlang::check_installed("ggplot2", "to draw the figure")
  if (!inherits(profile, "absentia_profile")) cli::cli_abort("{.arg profile} must come from {.fn presumption_profile}.")
  d <- profile$by_provision
  ord <- d |>
    dplyr::group_by(provision) |>
    dplyr::summarise(t = mean(true_share), .groups = "drop") |>
    dplyr::arrange(t)
  d$provision <- factor(d$provision, levels = ord$provision)
  truth <- dplyr::distinct(d, provision, true_share)
  ggplot2::ggplot(d, ggplot2::aes(y = provision)) +
    ggplot2::geom_segment(data = truth, ggplot2::aes(x = 0, xend = 100, yend = provision),
                          colour = "grey90", linewidth = 0.3) +
    ggplot2::geom_point(data = truth, ggplot2::aes(x = true_share), shape = 124, size = 5, colour = "black") +
    ggplot2::geom_point(ggplot2::aes(x = expected, colour = model, shape = model), size = 2.2) +
    ggplot2::scale_x_continuous("Share of documents with the provision (%)", limits = c(0, 100),
                                breaks = seq(0, 100, 25), expand = ggplot2::expansion(add = 2)) +
    ggplot2::scale_colour_manual(NULL, values = absentia_colours(length(unique(d$model)))) +
    ggplot2::scale_shape_manual(NULL, values = c(16, 17, 15, 18, 1, 2)[seq_along(unique(d$model))]) +
    ggplot2::labs(y = NULL, caption = "Vertical line: true share. Points: share each model expects without the text.") +
    theme_absentia(base_family, base_size)
}

#' Plot the leak: false presences where the model expected the provision and where it did not
#'
#' For each provision (absent by construction or by coding), the share of answers with text that
#' claim it anyway: open circle where the model did not expect the provision, filled circle where it
#' did. A long segment to the right is a presumption leaking into reading. Panels share one scale.
#'
#' @param disguise Output of [disguise_test()].
#' @param min_n Leave out comparisons with fewer answers than this in either group.
#' @inheritParams plot_presumptions
#' @return A ggplot object; requires the 'ggplot2' package.
#' @export
plot_disguise <- function(disguise, min_n = 10, base_family = "", base_size = 10) {
  rlang::check_installed("ggplot2", "to draw the figure")
  if (!inherits(disguise, "absentia_disguise")) cli::cli_abort("{.arg disguise} must come from {.fn disguise_test}.")
  d <- disguise$by_provision |> dplyr::filter(n_expected >= min_n, n_not_expected >= min_n)
  if (!nrow(d)) cli::cli_abort("No provision has at least {min_n} answers in both groups; lower {.arg min_n}.")
  ord <- d |>
    dplyr::group_by(provision) |>
    dplyr::summarise(t = mean(fp_expected - fp_not_expected)) |>
    dplyr::arrange(t)
  d$provision <- factor(d$provision, levels = ord$provision)
  ggplot2::ggplot(d, ggplot2::aes(y = provision)) +
    ggplot2::geom_segment(ggplot2::aes(x = fp_not_expected, xend = fp_expected, yend = provision),
                          colour = "grey60", linewidth = 0.4) +
    ggplot2::geom_point(ggplot2::aes(x = fp_not_expected), shape = 21, fill = "white", size = 2.2) +
    ggplot2::geom_point(ggplot2::aes(x = fp_expected), shape = 16, size = 2.2) +
    ggplot2::facet_wrap(~ model, nrow = 1) +                 # same scale in every panel
    ggplot2::scale_x_continuous("Claims the absent provision (%)", limits = c(0, 100),
                                breaks = seq(0, 100, 25), expand = ggplot2::expansion(add = 2)) +
    ggplot2::labs(y = NULL,
                  caption = "Open: the model did not expect the provision without the text. Filled: it did.") +
    theme_absentia(base_family, base_size)
}

#' A quiet theme for the plots
#'
#' Minimal: no grid, a thin x axis, left-aligned captions. Pass the font of your document.
#' @inheritParams plot_presumptions
#' @return A ggplot2 theme.
#' @export
theme_absentia <- function(base_family = "", base_size = 10) {
  rlang::check_installed("ggplot2")
  ggplot2::theme_minimal(base_size = base_size, base_family = base_family) +
    ggplot2::theme(panel.grid = ggplot2::element_blank(),
                   axis.ticks.x = ggplot2::element_line(colour = "grey40", linewidth = 0.3),
                   axis.line.x = ggplot2::element_line(colour = "grey40", linewidth = 0.3),
                   axis.title.x = ggplot2::element_text(size = base_size * 0.9, colour = "grey30",
                                                        margin = ggplot2::margin(t = 6)),
                   strip.text = ggplot2::element_text(size = base_size, hjust = 0, face = "plain"),
                   legend.position = "top", legend.justification = "left",
                   plot.caption = ggplot2::element_text(hjust = 0, colour = "grey30", size = base_size * 0.85),
                   plot.caption.position = "plot", plot.title.position = "plot",
                   panel.spacing = ggplot2::unit(1.2, "lines"))
}

absentia_colours <- function(n) c("#1b1b1b", "#c0392b", "#2c6e9b", "#7a7a7a", "#d68910", "#6c3483")[seq_len(n)]
