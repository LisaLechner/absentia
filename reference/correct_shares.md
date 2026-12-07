# Correct a model's coding for its known errors

After the test, you know how often a model is wrong for each category:
how often it reports a category the text lacks (false presence) and
misses one the text contains (false absence), and how much more often it
does so where it expected the category before reading. These two
functions use those error rates to correct the model's coding of your
full set of documents.

## Usage

``` r
correct_shares(
  coding,
  removals,
  threshold = 50,
  min_n = 10,
  draws = 1000,
  seed = 1
)

correct_coding(coding, removals, threshold = 50, min_n = 10)
```

## Arguments

- coding:

  The model's answers for your documents, from
  [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md)
  or
  [`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md):
  answers with the text (`condition = "with_text"`), and, to correct by
  expectation, answers without the text (`"without_text"`) for the same
  documents. Several answers per document and category (both wordings,
  repetitions) count as a majority vote; a tie counts as present.

- removals:

  Output of
  [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md):
  the test that gives the error rates. It must include the models in
  `coding`.

- threshold:

  A model expected a category in a document if its mean probability
  without the text was at least this many percent, as in
  [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md).

- min_n:

  Error rates based on fewer test answers than this are pooled: first
  over expectation, then over categories.

- draws:

  `correct_shares()`: number of simulation draws for the 90% interval.

- seed:

  `correct_shares()`: random seed for the draws.

## Value

`correct_shares()`: a tibble with one row per model and category:
`n_docs`, `observed_pct` (share coded present), `corrected_pct`,
`corrected_low` and `corrected_high` (90% interval), and the error rates
used, `false_presence_pct` and `false_absence_pct` (averaged over
expectation). `corrected_pct` is `NA` where the model is no better than
chance (false presence and false absence add up to 100% or more).

`correct_coding()`: a tibble with one row per model, document and
category: `claims_present` (the model's majority answer), `expected`
(`NA` without answers without the text), and `prob_present`, the
corrected probability that the category is present.

## Details

- `correct_shares()` corrects the share of documents that contain each
  category. The observed share mixes true presences with false
  presences; with the error rates, the true share can be recovered
  (Rogan and Gladen 1978), separately for documents where the model
  expected the category and where it did not.

- `correct_coding()` gives, for every document and category, the
  probability that the category is really present, given what the model
  said, what it expected, the error rates and the corrected share. Use
  these probabilities as weights, or to draw several corrected versions
  of the coding for a regression (multiple imputation; see the vignette
  `own-models`).

Both rest on one assumption: the model makes the same errors in your
documents as in the test, for the same category and expectation. The
test documents should therefore resemble your documents. For regression
estimates that hold without this assumption, hand-code a random sample
of your documents and combine it with the model's coding, for example
with design-based supervised learning (R package 'dsl').

## References

Rogan, W. J., and Gladen, B. (1978). Estimating prevalence from the
results of a screening test. American Journal of Epidemiology, 107(1),
71-76.
[doi:10.1093/oxfordjournals.aje.a112510](https://doi.org/10.1093/oxfordjournals.aje.a112510)

## See also

[`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md)
for the error rates,
[`compare_models()`](https://lisalechner.github.io/absentia/reference/compare_models.md)
to choose a model first.

## Examples

``` r
# The test: a removal test on the invented constitutions, with a simulated model.
mock <- model_mock(constitution_rights, c(free_expression = 0.95, environment = 0.7),
                   leak = 0.6, label = "Mock")
test <- make_removal_test(toy_constitutions, constitution_rights)
questions <- rbind(
  questions_without_text(toy_constitutions, constitution_rights, repetitions = 1),
  questions_with_text(test, constitution_rights, "a national constitution")
)
answers <- ask_models(questions, mock, tempfile(fileext = ".jsonl"), quiet = TRUE)
removals <- test_removals(answers, removal_truth(test))

# The coding to correct: here the same model's answers for the unedited constitutions.
coding <- answers[is.na(answers$version) | answers$version == "original", ]
correct_shares(coding, removals)
#> # A tibble: 8 × 9
#>   model category  n_docs observed_pct corrected_pct corrected_low corrected_high
#>   <chr> <chr>      <int>        <dbl>         <dbl>         <dbl>          <dbl>
#> 1 Mock  death_pe…     20           85          65.4          27.3           85.5
#> 2 Mock  environm…     20           75          15.8           0             76.4
#> 3 Mock  free_exp…     20           95          88.7           0            100  
#> 4 Mock  free_pre…     20           80          76.2          45.6           91.3
#> 5 Mock  judicial…     20          100         100            68.4          100  
#> 6 Mock  right_to…     20           80          67.6          41.6           85.7
#> 7 Mock  right_to…     20           90          87.5          53.0           99.2
#> 8 Mock  space_tr…     20           65          29.9           0             54.9
#> # ℹ 2 more variables: false_presence_pct <dbl>, false_absence_pct <dbl>
head(correct_coding(coding, removals))
#> # A tibble: 6 × 6
#>   model doc    category              claims_present expected prob_present
#>   <chr> <chr>  <chr>                 <lgl>          <lgl>           <dbl>
#> 1 Mock  arland death_penalty_ban     TRUE           TRUE           0.893 
#> 2 Mock  arland environment           TRUE           TRUE           0.148 
#> 3 Mock  arland free_expression       TRUE           TRUE           0.910 
#> 4 Mock  arland free_press            FALSE          FALSE          0.0851
#> 5 Mock  arland judicial_independence TRUE           FALSE          0.995 
#> 6 Mock  arland right_to_education    TRUE           TRUE           0.972 
```
