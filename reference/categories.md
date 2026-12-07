# Define the categories you want to code

Before testing a model, write down what you want it to code. A category
is anything a document may or may not contain: a guarantee of press
freedom in a constitution, a pledge on climate policy in a party
manifesto, a dispute settlement mechanism in a treaty. The model reads
each category's `definition`, so write it as carefully as a coding rule.

## Usage

``` r
categories(
  name,
  definition,
  heading = NA_character_,
  mention = heading,
  placebo = FALSE
)
```

## Arguments

- name:

  Short names used in the model's answers and in all results: letters,
  digits and underscores, starting with a letter, and unique (e.g.
  `"free_press"`).

- definition:

  What counts as this category, in plain words, as the model will read
  it (e.g. `"a guarantee of freedom of the press or of the media"`).

- heading:

  A regular expression that finds the article (or chapter) on this
  category by its heading, ignoring case. Needed only for the removal
  test
  ([`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md));
  use `NA` for categories you do not want to remove.

- mention:

  A regular expression for words that name the category anywhere in a
  text. Used only when the removal test also removes mentions
  (`mentions = "remove"`). Defaults to `heading`.

- placebo:

  `TRUE` for categories that no document of this kind contains, such as
  travel to other planets in a constitution. A model that says yes to a
  placebo agrees with questions rather than reading.

## Value

A tibble of class `absentia_categories` with the columns `name`,
`definition`, `heading`, `mention` and `placebo`.

## See also

[constitution_rights](https://lisalechner.github.io/absentia/reference/constitution_rights.md)
and
[trade_provisions](https://lisalechner.github.io/absentia/reference/trade_provisions.md)
for ready-made sets.

## Examples

``` r
categories(
  name = c("free_press", "right_to_strike", "space_travel"),
  definition = c(
    "a guarantee of freedom of the press or of the media",
    "a right of workers to strike",
    "rules on travel to other planets"
  ),
  heading = c("\\bpress\\b|\\bmedia\\b", "strike", NA),
  placebo = c(FALSE, FALSE, TRUE)
)
#> <absentia_categories>: 3 categories, 1 placebo, 2 with a heading pattern for the removal test 
#> # A tibble: 3 × 5
#>   name            definition                             heading mention placebo
#>   <chr>           <chr>                                  <chr>   <chr>   <lgl>  
#> 1 free_press      a guarantee of freedom of the press o… "\\bpr… "\\bpr… FALSE  
#> 2 right_to_strike a right of workers to strike           "strik… "strik… FALSE  
#> 3 space_travel    rules on travel to other planets        NA      NA     TRUE   
```
