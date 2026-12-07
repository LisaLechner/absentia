# Known presence for a deletion test

In an edited version the removed provision is absent
(`present = FALSE`); in the unedited version (or excerpt) it is present.
Pass this table as `truth` to
[`disguise_test()`](https://lisalechner.github.io/absentia/reference/disguise_test.md).

## Usage

``` r
ablation_truth(ablated)
```

## Arguments

- ablated:

  Output of
  [`ablate_docs()`](https://lisalechner.github.io/absentia/reference/ablate_docs.md).

## Value

A tibble: `doc`, `version`, `provision`, `present`.

## Examples

``` r
ablation_truth(ablate_docs(toy_agreements[1, ], desta_core))
#> # A tibble: 6 × 4
#>   doc   version                    provision          present
#>   <chr> <chr>                      <chr>              <lgl>  
#> 1 toy1  without dispute_settlement dispute_settlement FALSE  
#> 2 toy1  original                   dispute_settlement TRUE   
#> 3 toy1  without safeguards         safeguards         FALSE  
#> 4 toy1  original                   safeguards         TRUE   
#> 5 toy1  without anti_dumping       anti_dumping       FALSE  
#> 6 toy1  original                   anti_dumping       TRUE   
```
