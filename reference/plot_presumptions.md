# Plot what the models expect against the truth

One row per provision, ordered by its true share. The vertical tick is
the true share of documents that contain the provision; each dot is one
model's expectation without text. Dots to the right of the tick: the
model expects the provision more often than it occurs.

## Usage

``` r
plot_presumptions(profile, base_family = "", base_size = 10)
```

## Arguments

- profile:

  Output of
  [`presumption_profile()`](https://lisalechner.github.io/absentia/reference/presumption_profile.md).

- base_family:

  Font family (use the font of your document, e.g. "EB Garamond").

- base_size:

  Base font size.

## Value

A ggplot object; requires the 'ggplot2' package.

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  priors <- setNames(desta_core_shares$share / 100, desta_core_shares$provision)
  m <- model_mock(desta_core, priors)
  ans <- ask_models(expectation_items(toy_agreements, desta_core), m, tempfile(), quiet = TRUE)
  plot_presumptions(presumption_profile(ans, desta_core_shares, desta_core))
}
```
