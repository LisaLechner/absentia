# The probability that each document contains a category, from a hand-coded sample

For each model, category and answer of the model, the share of sampled
documents that really contain the category (with half a document added
to each count, so that no probability is exactly 0 or 1). Documents in
the sample get their hand coding. Use the probabilities as weights, or
to see which documents most need reading. For regressions, prefer
design-based supervised learning (R package 'dsl'), which also accounts
for the uncertainty of these probabilities.

## Usage

``` r
correct_coding(coding, truth)
```

## Arguments

- coding:

  The model's answers for all your documents, from
  [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md)
  or
  [`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md).
  Only answers with the text count; several answers per document and
  category (both wordings, repetitions) are averaged. Edited test copies
  (`version`) must be removed first.

- truth:

  The hand coding of a random sample of these documents: a data frame
  with `doc`, `category` and `present` (`TRUE` or `FALSE`).

## Value

A tibble with one row per model, document and category: `claims_present`
(the model's answer: present where at least half of its answers say so),
`prob_present`, and `hand_coded`.

## See also

[`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md)
for the corrected shares.

## Examples

``` r
reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
                    leak = 0.3, label = "Mock")
coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                     reads, tempfile(fileext = ".jsonl"), quiet = TRUE)
hand <- toy_constitutions_coding[toy_constitutions_coding$doc %in% toy_constitutions$id[1:10], ]
head(correct_coding(coding, hand))
#> # A tibble: 6 × 6
#>   model doc    category              claims_present prob_present hand_coded
#>   <chr> <chr>  <chr>                 <lgl>                 <dbl> <lgl>     
#> 1 Mock  arland death_penalty_ban     TRUE                      0 TRUE      
#> 2 Mock  arland environment           TRUE                      1 TRUE      
#> 3 Mock  arland free_expression       TRUE                      1 TRUE      
#> 4 Mock  arland free_press            FALSE                     0 TRUE      
#> 5 Mock  arland judicial_independence TRUE                      1 TRUE      
#> 6 Mock  arland right_to_education    TRUE                      1 TRUE      
```
