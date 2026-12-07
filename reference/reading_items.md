# Questions with text: what does the model read?

Builds one prompt per document (or edited document from
[`ablate_docs()`](https://lisalechner.github.io/absentia/reference/ablate_docs.md))
and wording, asking about all provisions at once. Asking about all of
them also hides which one was removed in a deletion test.

## Usage

``` r
reading_items(
  docs,
  provisions,
  doc_type,
  wordings = c("contains", "lacks"),
  evidence = FALSE
)
```

## Arguments

- docs:

  A data frame with `id` and `text`; the output of
  [`ablate_docs()`](https://lisalechner.github.io/absentia/reference/ablate_docs.md)
  works directly (its `version` column is kept).

- provisions:

  Output of
  [`provisions()`](https://lisalechner.github.io/absentia/reference/provisions.md).

- doc_type:

  What the documents are, as it reads after "Below is the text of", e.g.
  `"a trade agreement"`.

- wordings:

  See
  [`expectation_items()`](https://lisalechner.github.io/absentia/reference/expectation_items.md).

- evidence:

  Ask for a quoted passage with each "present" answer. Costs output
  tokens but makes errors easy to audit.

## Value

A tibble of items with columns `item`, `doc`, `version`, `condition`
(`"read"`), `wording`, `rep`, `n_chars` and `prompt`.

## Examples

``` r
ab <- ablate_docs(toy_agreements[1:2, ], desta_core)
items <- reading_items(ab, desta_core, "a trade agreement")
table(items$version)
#> 
#>                   original       without anti_dumping 
#>                          4                          4 
#> without dispute_settlement         without safeguards 
#>                          4                          4 
#>                without sps          without subsidies 
#>                          2                          2 
#>                without tbt 
#>                          2 
```
