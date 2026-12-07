# The answer key of a removal test

Lists, for every text in a removal test, whether each tested category is
present. Pass it as `truth` to
[`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md)
and, for the share of documents with each category, to
[`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md).

## Usage

``` r
removal_truth(test)
```

## Arguments

- test:

  Output of
  [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md).

## Value

A tibble: `doc`, `version`, `category`, `present`, `source` and
`mentions`.

## Details

The `source` column says how each answer is known: `"removed"` (absent
because its article was deleted), `"heading found"` (present, because an
article with a matching heading exists) or `"no heading"` (absent from
the unedited document because no heading matched). The last is a coding
by headings, and can be wrong if a category sits in an article with
another title.
[`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md)
therefore uses only the first two by default.

## Examples

``` r
removal_truth(make_removal_test(toy_constitutions[1, ], constitution_rights))
#> # A tibble: 12 × 6
#>    doc    version                       category         present source mentions
#>    <chr>  <chr>                         <chr>            <lgl>   <chr>  <chr>   
#>  1 arland free_expression removed       free_expression  FALSE   remov… kept    
#>  2 arland original                      free_expression  TRUE    headi… NA      
#>  3 arland judicial_independence removed judicial_indepe… FALSE   remov… kept    
#>  4 arland original                      judicial_indepe… TRUE    headi… NA      
#>  5 arland right_to_vote removed         right_to_vote    FALSE   remov… kept    
#>  6 arland original                      right_to_vote    TRUE    headi… NA      
#>  7 arland right_to_education removed    right_to_educat… FALSE   remov… kept    
#>  8 arland original                      right_to_educat… TRUE    headi… NA      
#>  9 arland original                      free_press       FALSE   no he… NA      
#> 10 arland environment removed           environment      FALSE   remov… kept    
#> 11 arland original                      environment      TRUE    headi… NA      
#> 12 arland original                      death_penalty_b… FALSE   no he… NA      
```
