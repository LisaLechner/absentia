# Plant near-absences: a test that needs no hand coding

A near-absence is a passage that names a category without containing it:
it states that the topic is important, promises rules for later, or
allows measures without regulating them. Such passages are the main
reason why language models report categories that a text does not
contain (false presences). This function puts one such passage into each
document, for each category that the document does not mention at all.
The edited text still lacks the category, so the right answer is known
by construction and nobody has to code anything by hand.

## Usage

``` r
make_near_absence_test(
  documents,
  categories,
  kind = "importance",
  topic = NULL,
  seed = 1
)
```

## Arguments

- documents:

  A data frame with a unique `id` and the `text` of each document. Where
  a document has at least four articles starting on their own line (e.g.
  `"Article 12"`), the passage becomes a new article ("Article 11 bis");
  otherwise, as in party manifestos or speeches, it becomes a paragraph
  of its own between two paragraphs (separated by a blank line).

- categories:

  Output of
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md).
  Each category needs a `mention` pattern, to make sure that the
  document does not mention it already.

- kind:

  Which near-absence to plant: `"importance"` (the topic is important
  and may be regulated later), `"later"` (a promise to adopt rules
  later) or `"exception"` (a permission that regulates nothing). Several
  kinds give one edited text each.

- topic:

  Short names of the categories as they would appear in a sentence, e.g.
  `c(free_press = "the freedom of the press")`. Defaults to the
  `definition`.

- seed:

  Random seed for where the passage is put (in the middle half of the
  document). The random seed of your session stays unchanged.

## Value

A tibble with one row per text to send (`id`, `version`, `category`,
`edited`, `mentions`, `removed_headings`, `text`), as from
[`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md).
The answer key is attached; get it with
[`near_absence_truth()`](https://lisalechner.github.io/absentia/reference/near_absence_truth.md).

## Details

Plant the kinds of near-absence that your documents contain. A model
that ignores a statement of importance may still take a promise for
later or an exception for a rule.

## See also

[`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
for the error rates,
[`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md)
for the other test.

## Examples

``` r
test <- make_near_absence_test(toy_constitutions[1:3, ], constitution_rights)
table(test$version)
#> 
#> death_penalty_ban near-absence (importance) 
#>                                           2 
#>   free_expression near-absence (importance) 
#>                                           1 
#>        free_press near-absence (importance) 
#>                                           2 
near_absence_truth(test)
#> # A tibble: 5 × 6
#>   doc    version                                category present source mentions
#>   <chr>  <chr>                                  <chr>    <lgl>   <chr>  <chr>   
#> 1 arland free_press near-absence (importance)   free_pr… FALSE   plant… importa…
#> 2 arland death_penalty_ban near-absence (impor… death_p… FALSE   plant… importa…
#> 3 belmar free_expression near-absence (importa… free_ex… FALSE   plant… importa…
#> 4 belmar free_press near-absence (importance)   free_pr… FALSE   plant… importa…
#> 5 belmar death_penalty_ban near-absence (impor… death_p… FALSE   plant… importa…
```
