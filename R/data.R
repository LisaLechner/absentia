#' Nine core provisions of trade agreements (and one placebo), ready to use
#'
#' The question texts and article-title patterns used in Lechner (2026) for DESTA core provisions,
#' plus a placebo ("space_mining") that no trade agreement contains.
#' @format An `absentia_provisions` tibble with 10 rows.
"desta_core"

#' True shares of the core provisions in DESTA base treaties
#'
#' Share of the 507 DESTA base treaties with an English, readable text that contain each provision
#' (two-level provisions: substantive level only). Use as `truth` in [presumption_profile()] when
#' your trade agreements are drawn from this population.
#' @format A tibble: `provision`, `share` (0-100), `n`.
#' @source DESTA (Dür, Baccini and Elsig 2014), coding as used in Lechner (2026).
"desta_core_shares"

#' Six invented trade agreements
#'
#' Short agreements between invented countries, for examples and tests. Each article deals with one
#' provision; the agreements differ in which ones they contain.
#' @format A tibble: `id`, `description`, `text`.
"toy_agreements"
