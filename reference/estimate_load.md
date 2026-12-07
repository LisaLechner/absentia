# How big is a run? Calls, tokens and cost before sending anything

Token counts are estimated at about four characters per token, which is
close for English legal text and most current tokenisers. Use it to
choose between whole texts and excerpts, and to set the context window
of local models (the longest prompt must fit).

## Usage

``` r
estimate_load(
  items,
  models = 1,
  out_tokens = 150,
  price_in = NA,
  price_out = NA
)
```

## Arguments

- items:

  Output of
  [`expectation_items()`](https://lisalechner.github.io/absentia/reference/expectation_items.md)
  and/or
  [`reading_items()`](https://lisalechner.github.io/absentia/reference/reading_items.md).

- models:

  Number of models (or a list of models).

- out_tokens:

  Expected output tokens per call (about 15 per provision without
  evidence).

- price_in, price_out:

  Optional prices in US dollars per million input and output tokens.

## Value

A one-row tibble: `calls`, `tokens_in`, `tokens_out`,
`longest_prompt_tokens` and `cost` (`NA` without prices).

## Examples

``` r
items <- expectation_items(toy_agreements, desta_core)
estimate_load(items, models = 3, price_in = 3, price_out = 15)
#> # A tibble: 1 × 5
#>   calls tokens_in tokens_out longest_prompt_tokens  cost
#>   <dbl>     <dbl>      <dbl>                 <dbl> <dbl>
#> 1    72     41022      10800                   575 0.285
```
