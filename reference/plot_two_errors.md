# Plot the two errors of each model

Two panels on the same scale, false presences on the left and false
absences on the right, each rate with its interval. Without `by`, one
row per model, the model with the fewest errors on top; with
`by = "category"`, one row per category and one symbol per model. A
model far to the left in both panels works best. A model much further
right in one panel than in the other leans in one direction: choose it
only if the error it avoids is the one that would hurt your research
question more.

## Usage

``` r
plot_two_errors(errors, base_family = "", base_size = 10)
```

## Arguments

- errors:

  Output of
  [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md),
  with `by = NULL` or `by = "category"`.

- base_family:

  Font family. Use the font of your manuscript, e.g. `"EB Garamond"`.

- base_size:

  Base font size in points.

## Value

A ggplot object. Requires the 'ggplot2' package.

## See also

[`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md).

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  lean <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
                     leak = 0.6, label = "Leans to yes")
  reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
                      leak = 0.05, label = "Reads the text")
  questions <- questions_with_text(toy_constitutions, constitution_rights, "a constitution")
  answers <- ask_models(questions, list(lean, reads), tempfile(), quiet = TRUE)
  plot_two_errors(two_errors(answers, toy_constitutions_coding, draws = 200))
}
#> ℹ Pooled over 7 categories present in 35 to 90% of documents.
#>   Discrimination and threshold then depend on this mix: `by = "category"` shows
#>   each category.
#> This message is displayed once per session.
```
