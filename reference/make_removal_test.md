# Build a removal test from your documents

For each document and each category with a `heading` pattern, makes an
edited copy without that category (see
[`remove_category()`](https://lisalechner.github.io/absentia/reference/remove_category.md)).
In the copy, the category is absent by construction; in the unedited
document it is present, because its article was found. You get documents
with a known answer without coding anything by hand. Pass the result to
[`questions_with_text()`](https://lisalechner.github.io/absentia/reference/questions_with_text.md),
and its answer key,
[`removal_truth()`](https://lisalechner.github.io/absentia/reference/removal_truth.md),
to
[`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md).

## Usage

``` r
make_removal_test(
  documents,
  categories,
  unit = "article",
  mentions = "keep",
  excerpt = NA
)
```

## Arguments

- documents:

  A data frame with a unique `id` and the `text` of each document.

- categories:

  Output of
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md);
  categories without a `heading` are skipped.

- unit:

  `"article"` or `"chapter"`; see
  [`remove_category()`](https://lisalechner.github.io/absentia/reference/remove_category.md).

- mentions:

  `"keep"`, `"remove"`, or both (`c("keep", "remove")`) to build both
  versions.

- excerpt:

  `NA` to send whole texts, or a number of characters. With a number,
  the model sees an excerpt: the beginning of the document and the
  stretch where the removed article was. Each edited excerpt gets an
  unedited excerpt of the same place, so the two differ only by the
  removed article. Excerpts are much cheaper, but also easier to read
  than whole texts, so the errors you measure are a lower bound.

## Value

A tibble with one row per text to send: `id`, `version` (a label such as
`"original"` or `"free_press removed"`), `category` (the category the
edit concerns), `edited`, `mentions` (`"kept"` or `"removed"`),
`removed_headings` and `text`. The answer key is attached; get it with
[`removal_truth()`](https://lisalechner.github.io/absentia/reference/removal_truth.md).

## Examples

``` r
test <- make_removal_test(toy_constitutions, constitution_rights)
table(test$version)
#> 
#>     death_penalty_ban removed           environment removed 
#>                             7                            12 
#>       free_expression removed            free_press removed 
#>                            18                            11 
#> judicial_independence removed                      original 
#>                            17                            20 
#>    right_to_education removed         right_to_vote removed 
#>                            15                            17 
head(removal_truth(test))
#> # A tibble: 6 × 6
#>   doc    version                       category          present source mentions
#>   <chr>  <chr>                         <chr>             <lgl>   <chr>  <chr>   
#> 1 arland free_expression removed       free_expression   FALSE   remov… kept    
#> 2 arland original                      free_expression   TRUE    headi… NA      
#> 3 arland judicial_independence removed judicial_indepen… FALSE   remov… kept    
#> 4 arland original                      judicial_indepen… TRUE    headi… NA      
#> 5 arland right_to_vote removed         right_to_vote     FALSE   remov… kept    
#> 6 arland original                      right_to_vote     TRUE    headi… NA      
```
