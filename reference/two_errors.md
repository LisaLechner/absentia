# The two errors of a model, with intervals

A model can err in two ways: it can report a category that a text lacks
(a false presence, or false positive) or miss one that the text contains
(a false absence, or false negative). The two errors come from different
features of a text and need different checks, so `two_errors()` reports
them separately, together with two numbers from signal detection theory:

## Usage

``` r
two_errors(answers, truth, by = NULL, draws = 1000, seed = 1, level = 0.95)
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

  Number of bootstrap draws of documents for the intervals.

- seed:

  Random seed for the draws. The random seed of your session stays
  unchanged.

- level:

  Confidence level of the intervals.

## Value

A tibble with one row per model (and category): `n_docs`, `n_absent` and
`n_present` (document-category pairs without and with the category),
`false_presence_pct`, `false_absence_pct`, `discrimination`,
`threshold`, each with `_low` and `_high` for its interval. With a truth
that has no present categories (a near-absence test), only false
presences are given.

## Details

- **discrimination** (\\d'\\): how well the model tells present from
  absent, whatever it leans to. This is not the same as recall, which
  machine learning calls sensitivity.

- **threshold** (\\c\\): where the model puts the bar for "present".
  Below 0, it leans towards presence and makes more false presences;
  above 0, towards absence.

Discrimination and threshold assume the usual equal-variance model of
signal detection: one answer per document cannot test it. Pooled over
categories (`by = NULL`), both also depend on the mix of categories,
which can differ in how common and how hard they are; `by = "category"`
gives them for each category, and a note says when the shares of the
pooled categories differ widely. To say that one model errs more than
another, use
[`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md),
which compares them on the same documents: two separate intervals that
overlap do not show that two models are alike.

Two models with the same accuracy or kappa can lean in opposite
directions. Choose the model by the error that would hurt your research
question more: false presences inflate the spread of a category, false
absences hide it. A change of the prompt that lowers one error but
raises the other shifts the threshold without improving discrimination.

## Intervals

Intervals come from bootstrap draws of whole documents, because the
answers about one document depend on each other. Where few cases lie
behind a rate, the bootstrap can return an interval of width zero (0 per
cent false presences, interval 0 to 0); the intervals of the two errors
are therefore never narrower than a Wilson interval on the number of
document-category pairs.

## References

Macmillan, N. A., and Creelman, C. D. (2005). Detection Theory: A User's
Guide (2nd ed.). Lawrence Erlbaum.

Hautus, M. J. (1995). Corrections for extreme proportions and their
biasing effects on estimated values of d'. Behavior Research Methods,
Instruments, & Computers, 27(1), 46-51.

## See also

[`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md)
to compare models,
[`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md)
to draw the result,
[`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md)
for a test without hand coding,
[`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md)
to correct estimated shares with a hand-coded sample.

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
#> 1 mock      18       43         0               54.7                   40.0
#> # ℹ 10 more variables: false_presence_pct_high <dbl>, false_absence_pct <dbl>,
#> #   false_absence_pct_low <dbl>, false_absence_pct_high <dbl>,
#> #   discrimination <dbl>, discrimination_low <dbl>, discrimination_high <dbl>,
#> #   threshold <dbl>, threshold_low <dbl>, threshold_high <dbl>
```
