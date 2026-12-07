# Plot the leak: false presences where the model expected the provision and where it did not

For each provision (absent by construction or by coding), the share of
answers with text that claim it anyway: open circle where the model did
not expect the provision, filled circle where it did. A long segment to
the right is a presumption leaking into reading. Panels share one scale.

## Usage

``` r
plot_disguise(disguise, min_n = 10, base_family = "", base_size = 10)
```

## Arguments

- disguise:

  Output of
  [`disguise_test()`](https://lisalechner.github.io/absentia/reference/disguise_test.md).

- min_n:

  Leave out comparisons with fewer answers than this in either group.

- base_family:

  Font family (use the font of your document, e.g. "EB Garamond").

- base_size:

  Base font size.

## Value

A ggplot object; requires the 'ggplot2' package.
