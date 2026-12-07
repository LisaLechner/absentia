# How big is a run? Calls, tokens and cost before you start

Run this before
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
to see what a test will take, to choose between whole texts and
excerpts, and to set the context window of local models: the longest
prompt must fit. Tokens are estimated at four characters each, which is
close for English text.

## Usage

``` r
estimate_cost(
  questions,
  models = 1,
  output_tokens = 150,
  price_input = NA,
  price_output = NA
)
```

## Arguments

- questions:

  Output of
  [`questions_without_text()`](https://lisalechner.github.io/absentia/reference/questions_without_text.md)
  and/or
  [`questions_with_text()`](https://lisalechner.github.io/absentia/reference/questions_with_text.md).

- models:

  A model, a list of models, or the number of models.

- output_tokens:

  Expected answer length in tokens per call (about 15 per category
  without evidence).

- price_input, price_output:

  Optional prices in US dollars per million input and output tokens, as
  listed by the provider.

## Value

A one-row tibble: `calls`, `input_tokens`, `output_tokens`,
`longest_prompt_tokens` and `cost_usd` (`NA` without prices).

## Examples

``` r
questions <- questions_without_text(toy_constitutions, constitution_rights)
estimate_cost(questions, models = 3, price_input = 3, price_output = 15)
#> # A tibble: 1 × 5
#>   calls input_tokens output_tokens longest_prompt_tokens cost_usd
#>   <dbl>        <dbl>         <dbl>                 <dbl>    <dbl>
#> 1   240        78243         36000                   331    0.775
```
