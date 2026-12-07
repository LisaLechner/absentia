# Plot what each model presumes, before reading

One row per category, ordered from the most to the least common. The
black tick marks the share of documents that actually contain the
category. Each coloured point is one model: the share of documents it
expects to contain the category, when asked about each document without
its text. A point to the right of the tick: the model presumes the
category more often than it occurs. A point on a placebo row: the model
agrees with questions rather than reading.

## Usage

``` r
plot_expectations(expectations, base_family = "", base_size = 10)
```

## Arguments

- expectations:

  Output of
  [`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md).

- base_family:

  Font family. Use the font of your manuscript, e.g. `"EB Garamond"`.

- base_size:

  Base font size in points.

## Value

A ggplot object. Requires the 'ggplot2' package.

## Details

Each model keeps its symbol in all figures of the package. The figures
are black and white, as most journals print.

## See also

[`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md)
and
[`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md)
for where these presumptions lead to wrong answers.

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  beliefs <- c(free_expression = 0.95, right_to_vote = 0.9, death_penalty_ban = 0.4)
  mock <- model_mock(constitution_rights, beliefs, label = "Model A")
  questions <- questions_without_text(toy_constitutions, constitution_rights)
  answers <- ask_models(questions, mock, tempfile(), quiet = TRUE)
  expectations <- compare_expectations(answers, toy_constitutions_coding, constitution_rights)
  plot_expectations(expectations)
}
```
