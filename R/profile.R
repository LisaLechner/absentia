#' Step 0: what does the model expect, and how far is that from the truth?
#'
#' Compares the answers given without text with the true share of documents that contain each
#' provision.
#'
#' @param answers Output of [read_answers()] (rows with `condition == "expect"` are used).
#' @param truth Either a table of documents (`doc`, `provision`, `present`, with `present`
#'   `TRUE`/`FALSE` or 1/0): the true share is computed over the documents that were asked about.
#'   Or a table of shares (`provision`, `share`, 0-100), e.g. [desta_core_shares], when the documents
#'   are a sample from a known population. Placebo provisions get a true share of 0.
#' @param provisions Optional, output of [provisions()], to mark placebo provisions.
#' @return A list of class `absentia_profile`:
#'   * `by_provision`: per model and provision the true share, the expected share (mean probability
#'     of presence without text), the share of "present" answers, and the gap (expected - true);
#'   * `by_model`: per model the **bias** (mean gap: positive = expects too much), the **error**
#'     (mean absolute gap), the **ranking** (Spearman correlation of expected and true shares: does it
#'     know which provisions are common?), the **yes to placebos** and the **wording consistency**
#'     (share of answers where "contains" and "lacks" agree).
#' @seealso [disguise_test()] for step 1, [plot_presumptions()] for the figure.
#' @examples
#' priors <- setNames(desta_core_shares$share / 100, desta_core_shares$provision)
#' m <- model_mock(desta_core, priors)
#' ans <- ask_models(expectation_items(toy_agreements, desta_core), m, tempfile(), quiet = TRUE)
#' presumption_profile(ans, desta_core_shares, desta_core)
#' @export
presumption_profile <- function(answers, truth, provisions = NULL) {
  check_df(answers, c("model", "doc", "condition", "wording", "provision", "says_present", "p_present"),
           "answers", unique_id = FALSE)
  e <- answers[answers$condition == "expect", ]
  if (!nrow(e)) cli::cli_abort("No answers without text ({.field condition} {.val expect}) in {.arg answers}.")
  if (all(is.na(e$p_present))) cli::cli_abort("The answers without text carry no probabilities.")
  placebo <- character()
  if (!is.null(provisions)) {
    provisions <- as_provisions(provisions)
    placebo <- provisions$name[provisions$placebo]
  }
  ts <- true_shares(truth, e)
  bp <- e |>
    dplyr::group_by(model, provision) |>
    dplyr::summarise(n = dplyr::n(), expected = mean(p_present, na.rm = TRUE),
                     says_present = 100 * mean(says_present, na.rm = TRUE), .groups = "drop") |>
    dplyr::left_join(ts, by = "provision") |>
    dplyr::mutate(placebo = provision %in% placebo,
                  true_share = ifelse(placebo & is.na(true_share), 0, true_share),
                  gap = expected - true_share)
  cons <- e |>
    dplyr::select(model, doc, provision, rep, wording, says_present) |>
    tidyr::pivot_wider(names_from = wording, values_from = says_present, values_fn = function(x) x[1]) |>
    dplyr::group_by(model)
  cons <- if (all(c("contains", "lacks") %in% names(cons)))
    dplyr::summarise(cons, consistency = 100 * mean(contains == lacks, na.rm = TRUE), .groups = "drop") else
    dplyr::summarise(cons, consistency = NA_real_, .groups = "drop")
  bm <- bp |>
    dplyr::group_by(model) |>
    dplyr::summarise(
      bias = mean(gap[!placebo], na.rm = TRUE),
      error = mean(abs(gap[!placebo]), na.rm = TRUE),
      ranking = spearman(expected[!placebo], true_share[!placebo]),
      placebo_yes = if (any(placebo)) mean(says_present[placebo]) else NA_real_,
      .groups = "drop"
    ) |>
    dplyr::left_join(cons, by = "model")
  structure(list(by_provision = bp, by_model = bm), class = "absentia_profile")
}

true_shares <- function(truth, e) {
  if (!is.data.frame(truth)) cli::cli_abort("{.arg truth} must be a data frame.")
  truth <- tibble::as_tibble(truth)
  if (all(c("provision", "share") %in% names(truth))) {
    if (any(truth$share > 100 | truth$share < 0, na.rm = TRUE) || all(truth$share <= 1, na.rm = TRUE)) {
      cli::cli_warn("{.field share} should be in percent (0-100); check {.arg truth}.")
    }
    return(dplyr::transmute(truth, provision, true_share = share))
  }
  check_df(truth, c("doc", "provision", "present"), "truth", unique_id = FALSE)
  truth |>
    dplyr::filter(doc %in% e$doc) |>
    dplyr::group_by(provision) |>
    dplyr::summarise(true_share = 100 * mean(as.logical(present), na.rm = TRUE), n_true = dplyr::n(), .groups = "drop")
}

#' @export
print.absentia_profile <- function(x, ...) {
  cat(cli::rule(left = "Presumption profile (step 0: answers without text)"), "\n")
  cat(strwrap(paste("bias = mean(expected - true), error = mean |expected - true|, in percentage points;",
                    "ranking = does it know which provisions are common (Spearman); placebo_yes and",
                    "consistency in %.")), sep = "\n")
  print(dplyr::mutate(x$by_model, dplyr::across(dplyr::where(is.numeric), ~ round(.x, 2))), n = Inf)
  cat("\nBy provision\n")
  print(dplyr::mutate(dplyr::select(x$by_provision, model, provision, true_share, expected, gap, n),
                      dplyr::across(dplyr::where(is.numeric), ~ round(.x, 1))), n = Inf)
  invisible(x)
}

#' Step 1: does the expectation leak into reading?
#'
#' Uses documents whose truth is known, best from a deletion test ([ablate_docs()]), and the
#' answers given about the same documents without text. A provision that is absent but claimed is a
#' false presence. The test asks whether false presences are more frequent where the model expected
#' the provision, **within the same provision**, so that differences between provisions cannot
#' produce the result.
#'
#' @param answers Output of [read_answers()], with answers with text (`read`) and, for the leak,
#'   without text (`expect`) about the same `doc`s.
#' @param truth Known presence: [ablation_truth()] (columns `doc`, `version`, `provision`,
#'   `present`), or a table of coded documents (`doc`, `provision`, `present`) when the documents were
#'   read unedited.
#' @param threshold The model "expects" a provision when its mean probability without text is at
#'   least this (default 50).
#' @return A list of class `absentia_disguise`:
#'   * `rates`: per model the false presence and false absence rates with text;
#'   * `by_provision`: per model and provision the false presence rate where the provision was
#'     expected and where it was not;
#'   * `leak`: per model, **within provisions** (only provisions where the model expected the
#'     provision for some documents and not for others): the difference in false presence,
#'     expected minus not expected, in percentage points, and the odds ratio from a logit with
#'     provision and wording fixed effects (standard errors clustered by document when the
#'     'sandwich' package is installed); 0 and 1 mean no leak. And **between provisions**
#'     (`between_r`): the correlation of the mean expectation and the false presence rate across
#'     provisions, useful when a model expects each provision either always or never.
#'   * `mentions`: false presence by whether mentions were kept or removed (if both were tested).
#'   * `data`: the joined answers.
#' @seealso [presumption_profile()] for step 0, [plot_disguise()] for the figure.
#' @examples
#' priors <- setNames(desta_core_shares$share / 100, desta_core_shares$provision)
#' m <- model_mock(desta_core, priors, leak = 0.6)
#' ab <- ablate_docs(toy_agreements, desta_core)
#' items <- dplyr::bind_rows(expectation_items(toy_agreements, desta_core),
#'                           reading_items(ab, desta_core, "a trade agreement"))
#' ans <- ask_models(items, m, tempfile(), quiet = TRUE)
#' disguise_test(ans, ablation_truth(ab))
#' @export
disguise_test <- function(answers, truth, threshold = 50) {
  check_df(answers, c("model", "doc", "condition", "wording", "provision", "says_present"), "answers",
           unique_id = FALSE)
  check_df(truth, c("doc", "provision", "present"), "truth", unique_id = FALSE)
  if (!is.numeric(threshold) || threshold < 0 || threshold > 100) {
    cli::cli_abort("{.arg threshold} must be between 0 and 100.")
  }
  truth <- tibble::as_tibble(truth)
  truth$doc <- as.character(truth$doc)
  truth$present <- as.logical(truth$present)
  r <- answers[answers$condition == "read", ]
  by <- if ("version" %in% names(truth)) c("doc", "version", "provision") else c("doc", "provision")
  d <- dplyr::inner_join(r, truth, by = by)
  if (!nrow(d)) {
    cli::cli_abort(c("No answers with text match {.arg truth}.",
                     i = "Check {.field doc}, {.field version} and {.field provision}."))
  }
  d$mentions <- ifelse(grepl("mentions remove", d$version %||% ""), "removed", "kept")
  e <- answers[answers$condition == "expect", ]
  if (nrow(e)) {
    ex <- e |>
      dplyr::group_by(model, doc, provision) |>
      dplyr::summarise(p_expected = mean(p_present, na.rm = TRUE), .groups = "drop")
    d <- dplyr::left_join(d, ex, by = c("model", "doc", "provision")) |>
      dplyr::mutate(expected = p_expected >= threshold)
  } else {
    d$expected <- NA
  }
  pct <- function(x) 100 * mean(x, na.rm = TRUE)
  rates <- d |>
    dplyr::group_by(model) |>
    dplyr::summarise(false_presence = pct(says_present[!present]), n_absent = sum(!present),
                     false_absence = pct(!says_present[present]), n_present = sum(present), .groups = "drop")
  ab <- d[!d$present & !is.na(d$expected), ]
  bp <- ab |>
    dplyr::group_by(model, provision) |>
    dplyr::summarise(n_not_expected = sum(!expected), fp_not_expected = pct(says_present[!expected]),
                     n_expected = sum(expected), fp_expected = pct(says_present[expected]), .groups = "drop")
  leak <- dplyr::bind_rows(lapply(split(ab, ab$model), leak_model))
  men <- NULL
  if (length(unique(d$mentions)) > 1) {
    men <- d[!d$present, ] |>
      dplyr::group_by(model, mentions) |>
      dplyr::summarise(n = dplyr::n(), false_presence = pct(says_present), .groups = "drop")
  }
  structure(list(rates = rates, by_provision = bp, leak = leak, mentions = men, data = d),
            class = "absentia_disguise")
}

leak_model <- function(a) {
  a <- a[!is.na(a$says_present) & !is.na(a$expected), ]
  # between provisions: do provisions that are expected more often get claimed more often when absent?
  bt <- a |>
    dplyr::group_by(provision) |>
    dplyr::summarise(e = mean(p_expected, na.rm = TRUE), fp = mean(says_present), .groups = "drop")
  between <- if (nrow(bt) > 2) suppressWarnings(stats::cor(bt$e, bt$fp)) else NA_real_
  # within provisions: only provisions with both expected and not expected cases
  keep <- a |>
    dplyr::group_by(provision) |>
    dplyr::summarise(both = dplyr::n_distinct(expected) == 2, .groups = "drop")
  w <- a[a$provision %in% keep$provision[keep$both], ]
  out <- tibble::tibble(model = a$model[1], n = nrow(a), n_within = nrow(w),
                        provisions_within = sum(keep$both), difference_pp = NA_real_,
                        odds_ratio = NA_real_, lower = NA_real_, upper = NA_real_, clustered = FALSE,
                        between_r = between)
  if (!nrow(w) || length(unique(w$says_present)) < 2) return(out)
  dd <- w |>
    dplyr::group_by(provision) |>
    dplyr::summarise(d = mean(says_present[expected]) - mean(says_present[!expected]), n = dplyr::n(),
                     .groups = "drop")
  out$difference_pp <- 100 * stats::weighted.mean(dd$d, dd$n)
  f <- if (length(unique(w$provision)) > 1) says_present ~ expected + provision else says_present ~ expected
  if (length(unique(w$wording)) > 1) f <- stats::update(f, . ~ . + wording)
  m <- suppressWarnings(stats::glm(f, family = stats::binomial, data = w))
  b <- stats::coef(m)["expectedTRUE"]
  out$clustered <- requireNamespace("sandwich", quietly = TRUE) && length(unique(w$doc)) > 1
  v <- if (out$clustered) {
    sandwich::vcovCL(m, cluster = w$doc)["expectedTRUE", "expectedTRUE"]
  } else {
    stats::vcov(m)["expectedTRUE", "expectedTRUE"]
  }
  if (is.finite(b) && is.finite(v) && sqrt(v) < 10 && abs(b) < log(1000)) {   # no estimate under separation
    out$odds_ratio <- exp(b)
    out$lower <- exp(b - 1.96 * sqrt(v))
    out$upper <- exp(b + 1.96 * sqrt(v))
  }
  out
}

#' @export
print.absentia_disguise <- function(x, ...) {
  r1 <- function(t) dplyr::mutate(t, dplyr::across(dplyr::where(is.numeric), ~ round(.x, 1)))
  cat(cli::rule(left = "Disguise test (step 1: answers with text, truth known)"), "\n")
  cat("Error rates with text (%)\n")
  print(r1(x$rates), n = Inf)
  cat("\nFalse presence (%) where the provision is absent, by expectation without text\n")
  print(r1(x$by_provision), n = Inf)
  cat("\nLeak\n")
  cat(strwrap(paste("Within provisions: difference in false presence (percentage points) and odds ratio,",
                    "expected vs not expected (0 and 1 = no leak), only provisions with both kinds of cases.",
                    "between_r: across provisions, correlation of mean expectation and false presence.")),
      sep = "\n")
  print(dplyr::mutate(x$leak, dplyr::across(c(difference_pp, odds_ratio, lower, upper, between_r), ~ round(.x, 2))),
        n = Inf, width = Inf)
  if (!is.null(x$mentions)) {
    cat("\nFalse presence (%) with mentions kept vs removed\n")
    print(r1(x$mentions))
  }
  invisible(x)
}

spearman <- function(x, y) {
  ok <- stats::complete.cases(x, y)
  if (sum(ok) < 3) return(NA_real_)
  suppressWarnings(stats::cor(x[ok], y[ok], method = "spearman"))
}
