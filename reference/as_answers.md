# Use answers collected elsewhere

Turns a table of answers from another pipeline into the form
[`presumption_profile()`](https://lisalechner.github.io/absentia/reference/presumption_profile.md)
and
[`disguise_test()`](https://lisalechner.github.io/absentia/reference/disguise_test.md)
expect, and adds `says_present` and `p_present`.

## Usage

``` r
as_answers(data)
```

## Arguments

- data:

  A data frame with `model`, `doc`, `condition` (`"expect"` for
  questions without text, `"read"` with text), `wording` (`"contains"`
  or `"lacks"`), `provision` and `answer` (`"yes"`/`"no"`); optionally
  `probability` (0-100, the probability that the answer is yes),
  `version` and `rep`.

## Value

A tibble like the output of
[`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md).

## Examples

``` r
as_answers(data.frame(model = "m", doc = "a1", condition = "expect", wording = "lacks",
                      provision = "anti_dumping", answer = "no", probability = 10))
#> # A tibble: 1 × 12
#>   model doc   condition wording provision    answer probability version evidence
#>   <chr> <chr> <chr>     <chr>   <chr>        <chr>        <dbl> <lgl>   <lgl>   
#> 1 m     a1    expect    lacks   anti_dumping no              10 NA      NA      
#> # ℹ 3 more variables: rep <int>, says_present <lgl>, p_present <dbl>
```
