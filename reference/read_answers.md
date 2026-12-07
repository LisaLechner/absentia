# Read the answers into a table

One row per model, call and provision, with the yes/no answer, the
probability (questions without text) and what the answer claims.
`says_present` is `TRUE` when the model says the provision is in the
document ("contains: yes" or "lacks: no"); `p_present` is the
probability that it is. For each call the last answer that is not an
error counts.

## Usage

``` r
read_answers(file)
```

## Arguments

- file:

  The `.jsonl` file written by
  [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md).

## Value

A tibble with columns `model`, `doc`, `version`, `condition`, `wording`,
`rep`, `provision`, `answer`, `probability`, `evidence`, `says_present`
and `p_present`.

## See also

[`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md)
to bring answers collected elsewhere into this form.
