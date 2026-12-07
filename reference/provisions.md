# Define the provisions to check

A provision is something a document may or may not contain: a dispute
settlement mechanism, a clause on royalties, a gender equality
commitment. Each provision needs a short name (used as the key in the
model's JSON answer), a question text the model sees and, for the
deletion test only, a regular expression that finds the article dealing
with it.

## Usage

``` r
provisions(
  name,
  label,
  pattern = NA_character_,
  mention = pattern,
  placebo = FALSE
)
```

## Arguments

- name:

  Short names: letters, digits and underscores, starting with a letter;
  unique.

- label:

  What the model is asked about, in plain words. Be as precise as your
  coding rules: the model can only be as right as the question is clear.

- pattern:

  Regular expressions (case-insensitive) matched against article or
  chapter titles by
  [`ablate()`](https://lisalechner.github.io/absentia/reference/ablate.md).
  `NA` where no deletion test is planned.

- mention:

  Regular expressions for words that name the provision anywhere in a
  text, used by
  [`ablate()`](https://lisalechner.github.io/absentia/reference/ablate.md)
  with `mentions = "remove"`. Defaults to `pattern`.

- placebo:

  `TRUE` for provisions no document of this kind contains. "Present"
  answers to a placebo show a plain yes-bias rather than a presumption.

## Value

A tibble of class `absentia_provisions` with columns `name`, `label`,
`pattern`, `mention` and `placebo`.

## See also

[desta_core](https://lisalechner.github.io/absentia/reference/desta_core.md)
for a ready-made set for trade agreements.

## Examples

``` r
p <- provisions(
  name = c("dispute_settlement", "anti_dumping", "space_mining"),
  label = c("a mechanism to settle disputes between the parties",
            "rules on anti-dumping measures",
            "rules on mining on celestial bodies"),
  pattern = c("disput|arbitrat", "dumping", NA),
  placebo = c(FALSE, FALSE, TRUE)
)
p
#> <absentia_provisions>: 3 provisions, 1 placebo, 2 with a pattern for the deletion test 
#> # A tibble: 3 × 5
#>   name               label                               pattern mention placebo
#>   <chr>              <chr>                               <chr>   <chr>   <lgl>  
#> 1 dispute_settlement a mechanism to settle disputes bet… disput… disput… FALSE  
#> 2 anti_dumping       rules on anti-dumping measures      dumping dumping FALSE  
#> 3 space_mining       rules on mining on celestial bodies NA      NA      TRUE   
```
