# Send the questions to the models

Sends every question to every model and saves each answer, as it
arrives, to a file with one line per call (JSON lines). Besides the
answer, each line records the model's settings, the system prompt, the
tokens used, the time and the package version: the file is the full
record of your run.

## Usage

``` r
ask_models(questions, models, file, workers = 1, quiet = FALSE)
```

## Arguments

- questions:

  Output of
  [`questions_without_text()`](https://lisalechner.github.io/absentia/reference/questions_without_text.md)
  and/or
  [`questions_with_text()`](https://lisalechner.github.io/absentia/reference/questions_with_text.md),
  combined with
  [`dplyr::bind_rows()`](https://dplyr.tidyverse.org/reference/bind_rows.html).
  Questions written elsewhere work too: a table with `question_id`,
  `doc`, `condition` (`"without_text"` or `"with_text"`), `wording` and
  `prompt`, and optionally `system`, your own system prompt for each
  question.

- models:

  A model (see
  [models](https://lisalechner.github.io/absentia/reference/models.md))
  or a list of models.

- file:

  Path of the file for the answers, ending in `.jsonl`. Keep it.

- workers:

  How many calls to run at the same time (in separate processes; always
  one on Windows). Keep one for a model on your own computer, which
  answers one question at a time.

- quiet:

  If `TRUE`, show no progress messages.

## Value

The answers, as returned by
[`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md),
invisibly.

## Details

Each model first gets a single call. If that call fails, because of a
missing API key, a wrong model name or a server that is not running,
`ask_models()` stops with the error before any further calls are made.

If a run stops, because a laptop went to sleep or a server did not
answer, call `ask_models()` again with the same file. Calls that already
have an answer are skipped, and calls that failed are tried again.

The instruction the model receives along with each question (the system
prompt) depends on the question. With a text, the model is told to
answer only from the text. Without a text it is not, because many models
refuse to answer when told to use a text they were not given. To repeat
an earlier study with its own system prompt, add a column `system` to
`questions`.

## See also

[`estimate_cost()`](https://lisalechner.github.io/absentia/reference/estimate_cost.md)
for the size of a run before you start it.

## Examples

``` r
mock <- model_mock(constitution_rights, c(free_expression = 0.95))
questions <- questions_without_text(toy_constitutions[1:2, ], constitution_rights)
answers <- ask_models(questions, mock, tempfile(fileext = ".jsonl"))
#> 8 calls to make, 0 already answered.
#> ✔ All 8 calls answered.
head(answers)
#> # A tibble: 6 × 12
#>   model doc    version condition  wording repetition category answer probability
#>   <chr> <chr>  <chr>   <chr>      <chr>        <int> <chr>    <chr>        <dbl>
#> 1 mock  arland NA      without_t… contai…          1 free_ex… no              93
#> 2 mock  arland NA      without_t… contai…          1 judicia… yes             45
#> 3 mock  arland NA      without_t… contai…          1 right_t… yes             69
#> 4 mock  arland NA      without_t… contai…          1 right_t… yes             56
#> 5 mock  arland NA      without_t… contai…          1 free_pr… no              45
#> 6 mock  arland NA      without_t… contai…          1 environ… yes             54
#> # ℹ 3 more variables: evidence <chr>, claims_present <lgl>, prob_present <dbl>
```
