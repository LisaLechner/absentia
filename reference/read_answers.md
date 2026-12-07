# Read the answers into a table

Turns the answer file written by
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
into one row per model, question and category. Because a category can be
asked about in two wordings ("contains" and "lacks"), each answer is
also translated into a claim: `claims_present` is `TRUE` when the model
says the category is in the document ("contains: yes" or "lacks: no"),
and `prob_present` is the probability it gives for that (questions
without text only). If a question was answered more than once, the
latest answer counts.

## Usage

``` r
read_answers(file)
```

## Arguments

- file:

  The answer file written by
  [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md).

## Value

A tibble with the columns `model`, `doc`, `version`, `condition`,
`wording`, `repetition`, `category`, `answer`, `probability`,
`evidence`, `claims_present` and `prob_present`.

## See also

[`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md)
for answers collected with other tools.
