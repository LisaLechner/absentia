#' Rights in national constitutions, ready to use
#'
#' Seven rights that constitutions may or may not grant, from the almost universal (freedom of
#' expression) to the less common (a ban on the death penalty), plus a placebo (`space_travel`)
#' that no constitution contains. Each has the definition the model reads and a heading pattern for
#' the removal test. Use them as they are, or as a template for your own [categories()].
#' @format An `absentia_categories` tibble with 8 rows: `name`, `definition`, `heading`, `mention`,
#'   `placebo`.
#' @source Written for this package.
#' @seealso [toy_constitutions] to try them on.
"constitution_rights"

#' Twenty invented constitutions
#'
#' Short constitutions of invented countries, for examples and tests. Each article deals with one
#' subject, and the constitutions differ in which [constitution_rights] they grant, about as
#' often as real constitutions do: nearly all protect freedom of expression, about a third ban the
#' death penalty, none regulates travel to other planets.
#' @format A tibble with 20 rows: `id`, `description` (e.g. "the constitution of the Republic of
#'   Arland, adopted in 1957") and `text`.
#' @source Invented for this package: the countries, the texts and the coding are fictional.
#' @seealso [toy_constitutions_coding] for which constitution grants which right.
"toy_constitutions"

#' Which invented constitution grants which right
#'
#' The coding of [toy_constitutions]: one row per constitution and right. Use it as `truth` in
#' [compare_expectations()] and [test_removals()].
#' @format A tibble with 140 rows: `doc`, `category` and `present` (`TRUE` or `FALSE`).
#' @source Invented for this package, together with [toy_constitutions].
"toy_constitutions_coding"

#' Nine core provisions of trade agreements
#'
#' The definitions and heading patterns used for core provisions of trade agreements in Lechner
#' (2026), with a placebo (`space_mining`) that no trade agreement contains. A real-world set to go
#' with [trade_provision_shares].
#' @format An `absentia_categories` tibble with 10 rows.
#' @source Definitions written for this package, following the coding rules of the Design of
#'   Trade Agreements (DESTA) database: Dür, A., Baccini, L. and Elsig, M. (2014). The design of
#'   international trade agreements: introducing a new dataset. Review of International
#'   Organizations 9(3), 353-375. \doi{10.1007/s11558-013-9179-8}
"trade_provisions"

#' How common the core provisions are in trade agreements
#'
#' The share of the 507 DESTA base treaties with an English, readable text that contain each of the
#' [trade_provisions] (for intellectual property, procurement and services: substantive provisions
#' only). Use it as `truth` in [compare_expectations()] when your trade agreements come from this
#' population.
#' @format A tibble: `category`, `share` (in percent) and `n` (number of treaties).
#' @source Computed by the package author from the Design of Trade Agreements (DESTA) database,
#'   <https://www.designoftradeagreements.org>: Dür, A., Baccini, L. and Elsig, M. (2014). The
#'   design of international trade agreements: introducing a new dataset. Review of International
#'   Organizations 9(3), 353-375. \doi{10.1007/s11558-013-9179-8}. Only these aggregate shares
#'   are included, not the DESTA data themselves.
"trade_provision_shares"
