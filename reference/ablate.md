# Remove a provision from a text, so that its absence is known

Splits the text at article (or chapter) headings, drops every unit whose
heading matches `pattern`, and renumbers the remaining units and the
references to them, so that no gap in the numbering gives the deletion
away. Sentences that refer to a removed article are dropped too. With
`mentions = "remove"` every sentence that names the provision is dropped
as well; comparing both versions separates a presumption ("trade
agreements have this") from a mention ("the text names it somewhere").

## Usage

``` r
ablate(
  text,
  pattern,
  unit = c("article", "chapter"),
  mentions = c("keep", "remove"),
  mention = pattern
)
```

## Arguments

- text:

  One document.

- pattern:

  Regular expression (case-insensitive) matched against the heading line
  and the line after it (where many documents put the title).

- unit:

  `"article"` or `"chapter"`.

- mentions:

  `"keep"` or `"remove"` (see above).

- mention:

  Regular expression for mentions (default: `pattern`).

## Value

A list: `text` (edited), `removed` (titles of removed units),
`n_removed`, `n_mentions_removed`, `ok` (`TRUE` if something was
removed) and `pos` (character position where the removed text began).

## Details

The edit is mechanical. Check it with
[`ablation_report()`](https://lisalechner.github.io/absentia/reference/ablation_report.md)
before sending anything to a model.

## See also

[`ablate_docs()`](https://lisalechner.github.io/absentia/reference/ablate_docs.md)
for many documents and provisions at once.

## Examples

``` r
a <- ablate(toy_agreements$text[1], "safeguard")
a$removed
#> [1] "Article 3 Bilateral safeguard measures"
cat(a$text)
#> FREE TRADE AGREEMENT BETWEEN ARLAND AND BELMAR
#> 
#> The Republic of Arland and the Kingdom of Belmar, desiring to strengthen their economic relations, have agreed as follows:
#> 
#> Article 1
#> Objectives
#> 
#> The Parties establish a free trade area. Its objectives are to expand trade in goods between them.
#> 
#> Article 2
#> Elimination of customs duties
#> 
#> Each Party shall eliminate customs duties on originating goods in accordance with Annex I.
#> 
#> Article 3
#> Anti-dumping measures
#> 
#> The Parties retain their rights and obligations under Article VI of GATT 1994 with regard to dumped imports.
#> 
#> Article 4
#> Settlement of disputes
#> 
#> Any dispute concerning the interpretation of this Agreement shall be referred to the Joint Committee. If it is not resolved within 60 days, either Party may request an arbitration panel.
#> 
#> Article 5
#> Joint Committee
#> 
#> A Joint Committee is established.
#> 
#> Article 6
#> Entry into force
#> 
#> This Agreement shall enter into force on the first day of the second month after the Parties have notified each other.
#> 
#> Done at Arland City in 1998.
```
