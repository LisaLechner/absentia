# Draw the model's shares next to the corrected ones

One row per category, with a key above the panel. An open circle marks
the share the model reports, a filled circle the share corrected with
the hand-coded sample, with its interval. The thin line between them is
the model's bias in this corpus. With `by` in
[`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md)
and two groups, `show = "difference"` draws the difference between the
groups instead, against a line at zero: the place where a model can
report a trend that the texts do not contain.

## Usage

``` r
plot_correction(
  corrections,
  show = c("shares", "difference"),
  base_family = "",
  base_size = 10
)
```

## Arguments

- corrections:

  The output of
  [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md),
  for one model. Where the true share is known (in simulations, or in a
  corpus coded in full), add it as a column `true_pct`: it is then
  marked by a vertical bar.

- show:

  `"shares"` for the share of documents with each category (one panel
  per group), or `"difference"` for the difference between two groups.

- base_family:

  Font family. Use the font of your manuscript, e.g. `"EB Garamond"`.

- base_size:

  Base font size in points.

## Value

A ggplot object.

## See also

[`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md)

## Examples

``` r
reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
                    leak = 0.3, label = "Mock")
coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                     reads, tempfile(fileext = ".jsonl"), quiet = TRUE)
set.seed(2)
hand <- subset(toy_constitutions_coding, doc %in% sample(toy_constitutions$id, 10))
plot_correction(correct_with_sample(coding, hand))
#> No sampled document for 1 model-category-group combination: left out.
#> Warning: Unknown or uninitialised column: `true_pct`.
```
