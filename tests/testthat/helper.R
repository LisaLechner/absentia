mock_priors <- function() setNames(desta_core_shares$share / 100, desta_core_shares$provision)

toy_run <- function(leak = 0.8, reps = 1) {
  m <- model_mock(desta_core, mock_priors(), leak = leak, label = "leaky")
  ab <- ablate_docs(toy_agreements, desta_core)
  items <- dplyr::bind_rows(expectation_items(toy_agreements, desta_core, reps = reps),
                            reading_items(ab, desta_core, "a trade agreement"))
  f <- withr::local_tempfile(fileext = ".jsonl", .local_envir = parent.frame())
  list(ans = ask_models(items, m, f, quiet = TRUE), ab = ab, items = items, file = f, model = m)
}
