# Make the documents for a deletion test

For each document and provision with a `pattern`, removes the provision
(see
[`ablate()`](https://lisalechner.github.io/absentia/reference/ablate.md)).
In the edited version the provision is absent by construction; in the
unedited version it is present, because a unit dealing with it was
found. No coding by hand is needed.

## Usage

``` r
ablate_docs(
  docs,
  provisions,
  unit = "article",
  mentions = "keep",
  excerpt = NA
)
```

## Arguments

- docs:

  A data frame with `id` and `text`.

- provisions:

  Output of
  [`provisions()`](https://lisalechner.github.io/absentia/reference/provisions.md);
  provisions without a `pattern` are skipped.

- unit, mentions:

  See
  [`ablate()`](https://lisalechner.github.io/absentia/reference/ablate.md).
  `mentions = c("keep", "remove")` makes both versions.

- excerpt:

  `NA` (whole texts) or a number of characters. With a number, the model
  sees an excerpt: the beginning of the document (title, preamble, table
  of contents) and the stretch where the removed unit was. Each edited
  excerpt gets a matching unedited excerpt of the same place, so the
  pair differs only by the removed unit. Much cheaper; but excerpts make
  the task easier, so error rates are a lower bound.

## Value

A tibble: `id`, `version`, `provision`, `mentions`, `text`, `removed`.
The known presence per version and provision is in
[`ablation_truth()`](https://lisalechner.github.io/absentia/reference/ablation_truth.md).

## Examples

``` r
ab <- ablate_docs(toy_agreements, desta_core)
table(ab$version)
#> 
#>                        original            without anti_dumping 
#>                               6                               5 
#>      without dispute_settlement         without ipr_substantive 
#>                               5                               2 
#> without procurement_substantive              without safeguards 
#>                               1                               5 
#>    without services_substantive                     without sps 
#>                               2                               4 
#>               without subsidies                     without tbt 
#>                               4                               3 
head(ablation_truth(ab))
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
