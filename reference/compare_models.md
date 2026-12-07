# Compare the models: which one to choose?

Brings the two tests together in one table, one row per model, ordered
from the fewest wrong answers to the most. Use it, with
[`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md),
to decide which models to run on your full corpus, and which to leave
out.

## Usage

``` r
compare_models(expectations, removals)
```

## Arguments

- expectations:

  Output of
  [`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md).

- removals:

  Output of
  [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md).

## Value

A tibble with one row per model and the columns:

- `says_yes_but_absent_pct`: share of texts lacking a category in which
  the model reports it (false presence);

- `says_no_but_there_pct`: share of texts containing a category in which
  it does not report it (false absence);

- `placebo_yes_pct`: yes answers to placebo categories, without the
  text;

- `errors_follow_expectations`: correlation across categories between
  how strongly the model expects a category and how often it reports it
  when missing (0: no link, 1: its errors follow its expectations);

- `extra_errors_when_expected`, `odds_ratio`, `odds_ratio_low`,
  `odds_ratio_high`: the same link within categories (see
  [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md));

- `expectation_error`: how far the model's expectations are from the
  true shares (percentage points).

## Details

A good model for coding reports few missing categories, misses few
categories that are there, does not say yes to placebos, and its few
wrong reports do not follow its expectations. A model whose wrong
reports follow its expectations (`errors_follow_expectations` near 1, a
large `extra_errors_when_expected`) fills in what is usual: on your full
corpus, it will hide absence exactly where presence is expected.

## See also

[`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md)
for the figure.
