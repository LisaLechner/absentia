# Compare the errors of models on the same documents

Is one model really better than another, or does it only look so?
`compare_errors()` takes the differences between every pair of models in
their false presences, false absences, discrimination and threshold, on
the documents that both models answered, with intervals from bootstrap
draws of these documents. Because both models are scored on the same
draws, what the documents have in common cancels, and the interval of a
difference is usually much narrower than two separate intervals suggest.
Say that two models differ only where the interval of the difference
excludes zero (`excludes_zero`), and look at the size of the difference,
not only at this label: with many models there are many pairs, and some
intervals exclude zero by chance (with 8 models, 28 pairs and 4
measures, about 6 of 112 at the 95 per cent level). To compare every
model with one reference model only, pass `against`. Where the bootstrap
interval has width zero (both models never err on a measure, say),
`excludes_zero` is `NA`: such an interval says nothing about a
difference.

## Usage

``` r
compare_errors(
  answers,
  truth,
  against = NULL,
  draws = 1000,
  seed = 1,
  level = 0.95
)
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

- against:

  `NULL` for every pair of models, or the name of one model: each other
  model is then compared with it (`model_b` is always `against`).

- draws:

  Number of bootstrap draws of documents for the intervals.

- seed:

  Random seed for the draws. The random seed of your session stays
  unchanged.

- level:

  Confidence level of the intervals.

## Value

A tibble with one row per pair of models and measure: `model_a`,
`model_b`, `n_docs` (documents both answered), `measure`, `difference`
(`model_a` minus `model_b`; percentage points for the two errors),
`difference_low`, `difference_high`, and `excludes_zero`.

## References

Gelman, A., and Stern, H. (2006). The difference between "significant"
and "not significant" is not itself statistically significant. The
American Statistician, 60(4), 328-331.

## See also

[`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
for each model on its own.

## Examples

``` r
lean <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
                   leak = 0.6, label = "Leans to yes")
reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
                    leak = 0.05, label = "Reads the text")
questions <- questions_with_text(toy_constitutions, constitution_rights, "a constitution")
answers <- ask_models(questions, list(lean, reads), tempfile(), quiet = TRUE)
compare_errors(answers, toy_constitutions_coding, draws = 200)
#> # A tibble: 4 × 8
#>   model_a      model_b  n_docs measure difference difference_low difference_high
#>   <chr>        <chr>     <int> <chr>        <dbl>          <dbl>           <dbl>
#> 1 Leans to yes Reads t…     20 false_…      34.9           26.9           42.7  
#> 2 Leans to yes Reads t…     20 false_…       0              0              0    
#> 3 Leans to yes Reads t…     20 discri…      -2.14          -2.37          -1.89 
#> 4 Leans to yes Reads t…     20 thresh…      -1.07          -1.19          -0.943
#> # ℹ 1 more variable: excludes_zero <lgl>
```
