# Contributing to absentia

Thank you for helping. Bug reports, new model back-ends and new
reference truths are especially welcome.

- **Bugs:** open an issue with a minimal reproducible example (the
  [reprex](https://reprex.tidyverse.org) package helps). If the bug
  involves a model, say which model, server and settings, and include
  the relevant line of the `.jsonl` answer file. Never post API keys or
  confidential document text.
- **Pull requests:** fork, create a branch, add a test in
  `tests/testthat/` for every change, run `devtools::check()` and
  `lintr::lint_package()`, and add a line to `NEWS.md`.
- **Style:** tidyverse style, lines up to 100 characters, messages with
  `cli`.
- **Reference data:** a new table of shares needs a source and a short
  description of the population in `R/data.R` and the script that builds
  it in `data-raw/`.

By contributing you agree to follow the [Code of
Conduct](https://lisalechner.github.io/CODE_OF_CONDUCT.md).
