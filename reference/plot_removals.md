# Plot whether expectations change what the models report

For each category that was removed, the share of answers that still
report it: the open circle for documents where the model had not
expected the category, the filled circle for documents where it had. A
long line to the right means the model reports missing categories where
it expects them. All panels use the same scale.

## Usage

``` r
plot_removals(removals, min_n = 10, base_family = "", base_size = 10)
```

## Arguments

- removals:

  Output of
  [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md).

- min_n:

  Leave out categories with fewer answers than this in either group.

- base_family:

  Font family. Use the font of your manuscript, e.g. `"EB Garamond"`.

- base_size:

  Base font size in points.

## Value

A ggplot object. Requires the 'ggplot2' package.
