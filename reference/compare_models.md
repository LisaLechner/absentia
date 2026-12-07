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

- `false_presence_pct`: share of texts lacking a category in which the
  model says it is there;

- `false_absence_pct`: share of texts containing a category in which the
  model says it is absent;

- `placebo_yes_pct`: yes answers to placebo categories, without the
  text;

- `errors_follow_expectations`: correlation across categories between
  how strongly the model expects a category and how often it says the
  category is there when it is absent (0: no link, 1: its errors follow
  its expectations);

- `extra_errors_when_expected`, `odds_ratio`, `odds_ratio_low`,
  `odds_ratio_high`: the same link within categories (see
  [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md));

- `expectation_error`: how far the model's expectations are from the
  true shares (percentage points).

## Details

A good model for coding has few false presences (it rarely says an
absent category is there) and few false absences (it rarely misses a
category that is there), does not say yes to placebos, and its few
errors do not follow its expectations. A model whose errors follow its
expectations (`errors_follow_expectations` near 1, a large
`extra_errors_when_expected`) fills in what is usual: on your full
corpus, it will hide absence exactly where presence is expected.

## See also

[`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md)
for the figure.
