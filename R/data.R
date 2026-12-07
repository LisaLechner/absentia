#' Rights in national constitutions, ready to use
#'
#' Seven rights that constitutions may or may not grant, from the almost universal (freedom of
#' expression) to the less common (a ban on the death penalty), plus a placebo (`space_travel`)
#' that no constitution contains. Each has the definition the model reads and a heading pattern for
#' the removal test. Use them as they are, or as a template for your own [categories()].
#' @format An `absentia_categories` tibble with 8 rows: `name`, `definition`, `heading`, `mention`,
#'   `placebo`.
#' @seealso [toy_constitutions] to try them on.
"constitution_rights"

#' Six invented constitutions
#'
#' Short constitutions of invented countries, for examples and tests. Each article deals with one
#' subject, and the constitutions differ in which [constitution_rights] they grant: Estrel's, for
#' instance, has no freedom of expression, no elections and no independent courts.
#' @format A tibble with 6 rows: `id`, `description` (e.g. "the constitution of the Republic of
#'   Arland, adopted in 1994") and `text`.
#' @seealso [toy_constitutions_coding] for which constitution grants which right.
"toy_constitutions"

#' Which invented constitution grants which right
#'
#' The coding of [toy_constitutions]: one row per constitution and right. Use it as `truth` in
#' [compare_expectations()] and [test_removals()].
#' @format A tibble with 42 rows: `doc`, `category` and `present` (`TRUE` or `FALSE`).
"toy_constitutions_coding"

#' Nine core provisions of trade agreements
#'
#' The definitions and heading patterns used for core provisions of trade agreements in Lechner
#' (2026), with a placebo (`space_mining`) that no trade agreement contains. A real-world set to go
#' with [trade_provision_shares].
#' @format An `absentia_categories` tibble with 10 rows.
#' @source Design of Trade Agreements (DESTA) database (Dür, Baccini and Elsig 2014).
"trade_provisions"

#' How common the core provisions are in trade agreements
#'
#' The share of the 507 DESTA base treaties with an English, readable text that contain each of the
#' [trade_provisions] (for intellectual property, procurement and services: substantive provisions
#' only). Use it as `truth` in [compare_expectations()] when your trade agreements come from this
#' population.
#' @format A tibble: `category`, `share` (in percent) and `n` (number of treaties).
#' @source Design of Trade Agreements (DESTA) database (Dür, Baccini and Elsig 2014), coding as
#'   used in Lechner (2026).
"trade_provision_shares"
