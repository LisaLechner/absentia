# Questions with the text: what does the model report?

Asks the model, for each document, which categories the text contains.
Use it with the output of
[`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md),
which adds edited copies in which one category has been removed. All
categories are asked at once, so the question does not reveal which one
was removed.

## Usage

``` r
questions_with_text(
  documents,
  categories,
  document_type,
  wordings = c("contains", "lacks"),
  evidence = FALSE
)
```

## Arguments

- documents:

  A data frame with `id` and `text`, usually the output of
  [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md)
  (its `version` column is kept).

- categories:

  Output of
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md).

- document_type:

  What the documents are, as it reads after "Below is the text of", e.g.
  `"a national constitution"`.

- wordings:

  See
  [`questions_without_text()`](https://lisalechner.github.io/absentia/reference/questions_without_text.md).

- evidence:

  Ask the model to quote the passage behind each yes. This costs more
  output tokens, but makes errors easy to check by reading.

## Value

A tibble with one row per question: `question_id`, `doc`, `version`,
`condition` (`"with_text"`), `wording`, `repetition`, `n_chars` and
`prompt`.

## Examples

``` r
test <- make_removal_test(toy_constitutions[1:2, ], constitution_rights)
questions <- questions_with_text(test, constitution_rights, "a national constitution")
table(questions$version)
#> 
#>           environment removed       free_expression removed 
#>                             4                             2 
#> judicial_independence removed                      original 
#>                             4                             4 
#>    right_to_education removed         right_to_vote removed 
#>                             4                             4 
```
