# Plot which model works best for each category

One row per category; one symbol per model. The left panel shows how
often a model says a category is there, but the text lacks it (false
presence); the right panel how often it says the category is absent, but
the text contains it (false absence). For each category, the model
furthest to the left in both panels works best.

## Usage

``` r
plot_categories(
  removals,
  expectations = NULL,
  min_n = 10,
  base_family = "",
  base_size = 10
)
```

## Arguments

- removals:

  Output of
  [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md).

- expectations:

  Optional output of
  [`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md).
  If given, categories are ordered by how common they really are;
  otherwise by how strongly the models expect them.

- min_n:

  Leave out results based on fewer answers than this.

- base_family:

  Font family. Use the font of your manuscript, e.g. `"EB Garamond"`.

- base_size:

  Base font size in points.

## Value

A ggplot object. Requires the 'ggplot2' package.

## Details

Categories are ordered from the most common (top) to the rarest. A model
whose symbols move to the right towards the common categories in the
left panel fills in what is usual: it reports absent categories as
present where it expects them. Both panels use the same scale.

## See also

[`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md)
for the overall comparison,
[`plot_expectations()`](https://lisalechner.github.io/absentia/reference/plot_expectations.md)
for what the models expect.
