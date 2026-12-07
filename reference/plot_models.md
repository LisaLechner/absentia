# Plot which model to choose

The overall comparison: one row per model, ordered from the fewest wrong
answers (top) to the most. Each circle is one category, placed at the
share of wrong answers the model gives for it; the vertical bar is the
model's average over all categories. Further left is better in both
panels, which use the same scale.

## Usage

``` r
plot_models(removals, min_n = 10, base_family = "", base_size = 10)
```

## Arguments

- removals:

  Output of
  [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md).

- min_n:

  Leave out results based on fewer answers than this.

- base_family:

  Font family. Use the font of your manuscript, e.g. `"EB Garamond"`.

- base_size:

  Base font size in points.

## Value

A ggplot object. Requires the 'ggplot2' package.

## Details

- Left, false presence: the model says a category is there, but the text
  lacks it. These are the errors that presumptions produce.

- Right, false absence: the model says a category is not there, but the
  text contains it. A model could avoid the first error by saying no to
  everything; this panel shows whether it does.

## See also

[`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md)
for the comparison per category,
[`compare_models()`](https://lisalechner.github.io/absentia/reference/compare_models.md)
for a table.
