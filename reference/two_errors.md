# The two errors of a model, with intervals

A model can err in two ways: it can report a category that a text lacks
(a false presence, or false positive) or miss one that the text contains
(a false absence, or false negative). The two errors come from different
features of a text and need different checks, so `two_errors()` reports
them separately, together with two numbers from signal detection theory:

## Usage

``` r
two_errors(answers, truth, by = NULL, draws = 1000, seed = 1)
```

## Arguments

- answers:

  Output of
  [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md)
  or
  [`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md).
  Only answers to questions with text are used.

- truth:

  Which categories each text contains:
  [`near_absence_truth()`](https://lisalechner.github.io/absentia/reference/near_absence_truth.md),
  [`removal_truth()`](https://lisalechner.github.io/absentia/reference/removal_truth.md)
  or a hand coding with the columns `doc`, `category` and `present` (and
  `version`, if the answers concern edited copies).

- by:

  `NULL` for one row per model, or `"category"` for one row per model
  and category.

- draws:

  Number of bootstrap draws of documents for the 95% intervals.

- seed:

  Random seed for the draws. The random seed of your session stays
  unchanged.

## Value

A tibble with one row per model (and category): `n_docs`, `n_absent`,
`n_present`, `false_presence_pct`, `false_absence_pct`,
`discrimination`, `threshold`, each with `_low` and `_high` for the 95%
interval. With a truth that has no present categories (a near-absence
test), only false presences are given.

## Details

- **discrimination** (\\d'\\): how well the model tells present from
  absent, whatever it leans to. This is not the same as recall, which
  machine learning calls sensitivity.

- **threshold** (\\c\\): where the model puts the bar for "present".
  Below 0, it leans towards presence and makes more false presences;
  above 0, towards absence.

Two models with the same accuracy or kappa can lean in opposite
directions. Choose the model by the error that would hurt your research
question more: false presences inflate the spread of a category, false
absences hide it. A change of the prompt that lowers one error but
raises the other shifts the threshold without improving discrimination.

## See also

[`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md)
to draw the result,
[`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md)
for a test without hand coding,
[`correct_shares()`](https://lisalechner.github.io/absentia/reference/correct_shares.md)
to correct estimates with both rates.

## Examples

``` r
mock <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5), leak = 0.6)
test <- make_near_absence_test(toy_constitutions, constitution_rights)
answers <- ask_models(questions_with_text(test, constitution_rights, "a constitution"),
                      mock, tempfile(), quiet = TRUE)
two_errors(answers, near_absence_truth(test), draws = 200)
#> # A tibble: 1 × 16
#>   model n_docs n_absent n_present false_presence_pct false_presence_pct_low
#>   <chr>  <int>    <int>     <int>              <dbl>                  <dbl>
#> 1 mock      18       86         0               54.7                   41.8
#> # ℹ 10 more variables: false_presence_pct_high <dbl>, false_absence_pct <dbl>,
#> #   false_absence_pct_low <dbl>, false_absence_pct_high <dbl>,
#> #   discrimination <dbl>, discrimination_low <dbl>, discrimination_high <dbl>,
#> #   threshold <dbl>, threshold_low <dbl>, threshold_high <dbl>
```
