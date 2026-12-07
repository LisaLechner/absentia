# Use answers collected with other tools

If you already have answers from your own pipeline, bring them into the
form that
[`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md)
and
[`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md)
use.

## Usage

``` r
as_answers(data)
```

## Arguments

- data:

  A data frame with the columns `model`, `doc`, `condition`
  (`"without_text"` or `"with_text"`), `wording` (`"contains"` or
  `"lacks"`), `category` and `answer` (`"yes"` or `"no"`). Optional:
  `probability` (0-100, the probability that the answer is yes),
  `version`, `repetition` and `evidence`.

## Value

A tibble like the output of
[`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md).

## Examples

``` r
as_answers(data.frame(
  model = "my model", doc = "arland", condition = "without_text", wording = "lacks",
  category = "free_press", answer = "no", probability = 10
))
#> # A tibble: 1 × 12
#>   model    doc    condition wording category answer probability version evidence
#>   <chr>    <chr>  <chr>     <chr>   <chr>    <chr>        <dbl> <lgl>   <lgl>   
#> 1 my model arland without_… lacks   free_pr… no              10 NA      NA      
#> # ℹ 3 more variables: repetition <int>, claims_present <lgl>,
#> #   prob_present <dbl>
```
