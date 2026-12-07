# Check a deletion test before sending it

One row per document and provision: was a unit found, what was removed,
how much text went. Read the `removed` column: a pattern that matches
the wrong article is the most common mistake.

## Usage

``` r
ablation_report(ablated, docs)
```

## Arguments

- ablated:

  Output of
  [`ablate_docs()`](https://lisalechner.github.io/absentia/reference/ablate_docs.md).

- docs:

  The original documents.

## Value

A tibble: `doc`, `provision`, `mentions`, `removed` (titles of the
removed units), `chars_sent` and `chars_original`.

## Examples

``` r
ab <- ablate_docs(toy_agreements, desta_core)
ablation_report(ab, toy_agreements)
#> # A tibble: 31 × 6
#>    doc   provision          mentions removed           chars_sent chars_original
#>    <chr> <chr>              <chr>    <chr>                  <int>          <int>
#>  1 toy1  dispute_settlement keep     Article 5 Settle…       1109           1331
#>  2 toy1  safeguards         keep     Article 3 Bilate…       1030           1331
#>  3 toy1  anti_dumping       keep     Article 4 Anti-d…       1188           1331
#>  4 toy2  dispute_settlement keep     Article 8 Settle…       1538           1761
#>  5 toy2  safeguards         keep     Article 3 Bilate…       1459           1761
#>  6 toy2  anti_dumping       keep     Article 4 Anti-d…       1617           1761
#>  7 toy2  subsidies          keep     Article 5 Subsid…       1645           1761
#>  8 toy2  sps                keep     Article 6 Sanita…       1593           1761
#>  9 toy2  tbt                keep     Article 7 Techni…       1615           1761
#> 10 toy3  dispute_settlement keep     Article 11 Settl…       2021           2244
#> # ℹ 21 more rows
```
