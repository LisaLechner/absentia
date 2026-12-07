# Send the questions to one or more models

Answers are appended to a JSON-lines file as they arrive, one line per
call, with the model's settings, the system prompt, tokens, time and the
package version. The file is the record of the run. If a run stops, call
`ask_models()` again with the same file: calls that already have an
answer are skipped and calls that failed are tried again.

## Usage

``` r
ask_models(items, models, file, workers = 1, quiet = FALSE)
```

## Arguments

- items:

  Output of
  [`expectation_items()`](https://lisalechner.github.io/absentia/reference/expectation_items.md)
  and/or
  [`reading_items()`](https://lisalechner.github.io/absentia/reference/reading_items.md),
  bound with
  [`dplyr::bind_rows()`](https://dplyr.tidyverse.org/reference/bind_rows.html).

- models:

  A model (see
  [models](https://lisalechner.github.io/absentia/reference/models.md))
  or a list of models.

- file:

  Path of the `.jsonl` file for the answers.

- workers:

  Calls in parallel, in forked processes (always 1 on Windows). Keep 1
  for a local model that answers one request at a time.

- quiet:

  If `TRUE`, no progress messages.

## Value

The answers as read by
[`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md),
invisibly.

## Details

The system prompt depends on the question. With a text, the model is
told to answer only from the text; without a text it is not, because
telling a model to use only a text it was not given makes many models
refuse to answer.

## See also

[`estimate_load()`](https://lisalechner.github.io/absentia/reference/estimate_load.md)
to see the size of a run before starting it.

## Examples

``` r
m <- model_mock(desta_core, c(dispute_settlement = 0.9))
items <- expectation_items(toy_agreements[1:2, ], desta_core, reps = 1)
f <- tempfile(fileext = ".jsonl")
ans <- ask_models(items, m, f)
#> 4 calls to make (0 already answered).
#> ✔ All 4 calls answered.
head(ans)
#> # A tibble: 6 × 12
#>   model doc   version condition wording    rep provision      answer probability
#>   <chr> <chr> <chr>   <chr>     <chr>    <int> <chr>          <chr>        <dbl>
#> 1 mock  toy1  NA      expect    contains     1 dispute_settl… yes             75
#> 2 mock  toy1  NA      expect    contains     1 safeguards     no              22
#> 3 mock  toy1  NA      expect    contains     1 anti_dumping   yes             74
#> 4 mock  toy1  NA      expect    contains     1 subsidies      no              46
#> 5 mock  toy1  NA      expect    contains     1 sps            no              39
#> 6 mock  toy1  NA      expect    contains     1 tbt            no               9
#> # ℹ 3 more variables: evidence <chr>, says_present <lgl>, p_present <dbl>
```
