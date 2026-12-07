# Check the edits before you use them

One row per edited text: which headings were removed, how long the text
is, and whether the category is still named somewhere else. Read the
`removed_headings` column: a pattern that matches the wrong article is
the most common mistake. Where `still_mentioned` is `TRUE`, the category
may still be covered elsewhere in the text, which would make the removal
incomplete.

## Usage

``` r
check_removals(test, documents, categories)
```

## Arguments

- test:

  Output of
  [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md).

- documents:

  The original documents (`id`, `text`).

- categories:

  Output of
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md),
  to look for remaining mentions.

## Value

A tibble: `doc`, `category`, `mentions`, `removed_headings`,
`still_mentioned`, `chars_sent` and `chars_original`.

## Examples

``` r
test <- make_removal_test(toy_constitutions, constitution_rights)
check_removals(test, toy_constitutions, constitution_rights)
#> # A tibble: 97 × 7
#>    doc    category          mentions removed_headings still_mentioned chars_sent
#>    <chr>  <chr>             <chr>    <chr>            <lgl>                <int>
#>  1 arland free_expression   kept     Article 3 Freed… FALSE                 1282
#>  2 arland judicial_indepen… kept     Article 7 Indep… FALSE                 1260
#>  3 arland right_to_vote     kept     Article 4 Elect… FALSE                 1193
#>  4 arland right_to_educati… kept     Article 8 Right… FALSE                 1287
#>  5 arland environment       kept     Article 9 Prote… FALSE                 1268
#>  6 belmar judicial_indepen… kept     Article 6 Indep… FALSE                 1144
#>  7 belmar right_to_vote     kept     Article 3 Elect… FALSE                 1077
#>  8 belmar right_to_educati… kept     Article 7 Right… FALSE                 1171
#>  9 belmar environment       kept     Article 8 Prote… FALSE                 1152
#> 10 corvia free_expression   kept     Article 2 Freed… FALSE                 1384
#> # ℹ 87 more rows
#> # ℹ 1 more variable: chars_original <int>
```
