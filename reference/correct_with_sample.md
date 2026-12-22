# Correct a model's shares with a hand-coded random sample

The last step of a check: code a random sample of your documents by
hand, and use it to correct the share of documents that the model says
contain each category. The correction adds the model's average error in
the sample to its share in all documents:

## Usage

``` r
correct_with_sample(coding, sample_truth, level = 0.95)
```

## Arguments

- coding:

  The model's answers for all your documents, from
  [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md)
  or
  [`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md).
  Only answers with the text count. Several answers per document and
  category (both wordings, repetitions) are averaged.

- sample_truth:

  The hand coding of a random sample of these documents: a data frame
  with `doc`, `category` and `present` (`TRUE` or `FALSE`).

- level:

  Confidence level of the intervals.

## Value

A tibble with one row per model and category: `n_docs` (all documents
coded by the model), `n_sample`, `model_pct` (the model's share,
uncorrected), `sample_pct` (the share in the hand-coded sample alone),
`corrected_pct`, each estimate with `_low` and `_high`, and the model's
`false_presence_pct` and `false_absence_pct` in the sample. Intervals
use the normal approximation with the finite-population correction.

## Details

\$\$\hat{p} = \bar{s}\_{\mathrm{all}} + \overline{(t -
s)}\_{\mathrm{sample}}\$\$

where \\s\\ is what the model says and \\t\\ the hand coding. Both
errors enter: false presences pull the share up, false absences pull it
down, and only their balance in the sample is subtracted. The corrected
share is unbiased whatever errors the model makes, as long as the sample
is random. Where the model errs rarely, its interval is much narrower
than that of the sample alone, because only the disagreements vary.

Use it after
[`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
has shown which model to use. A model whose errors cancel in the share
can still be wrong about which documents contain a category: for
analyses at the level of documents, such as regressions, use
design-based supervised learning (R package 'dsl') with the same sample.

## See also

[`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
to choose the model first;
[`correct_shares()`](https://lisalechner.github.io/absentia/reference/correct_shares.md)
to correct with the error rates of a removal test instead of a
hand-coded sample.

## Examples

``` r
reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
                    leak = 0.3, label = "Mock")
coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                     reads, tempfile(fileext = ".jsonl"), quiet = TRUE)
set.seed(2)
sample_docs <- sample(toy_constitutions$id, 10)
hand <- toy_constitutions_coding[toy_constitutions_coding$doc %in% sample_docs, ]
correct_with_sample(coding, hand)
#> # A tibble: 7 × 13
#>   model category     n_docs n_sample model_pct sample_pct sample_low sample_high
#>   <chr> <chr>         <int>    <int>     <dbl>      <dbl>      <dbl>       <dbl>
#> 1 Mock  death_penal…     20       10      55           20       1.04        39.0
#> 2 Mock  environment      20       10      57.5         60      36.8         83.2
#> 3 Mock  free_expres…     20       10      87.5         90      75.8        100  
#> 4 Mock  free_press       20       10      65           50      26.3         73.7
#> 5 Mock  judicial_in…     20       10      85           80      61.0         99.0
#> 6 Mock  right_to_ed…     20       10      77.5         60      36.8         83.2
#> 7 Mock  right_to_vo…     20       10      85           80      61.0         99.0
#> # ℹ 5 more variables: corrected_pct <dbl>, corrected_low <dbl>,
#> #   corrected_high <dbl>, false_presence_pct <dbl>, false_absence_pct <dbl>
```
