# Plot what the models expect against what the documents contain

One row per category, ordered from the most to the least common. The
vertical line marks the share of documents that contain the category;
each point is one model's expectation, from the questions without text.
Points to the right of the line: the model expects the category more
often than it occurs.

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

## Examples

``` r
if (requireNamespace("ggplot2", quietly = TRUE)) {
  beliefs <- c(free_expression = 0.95, right_to_vote = 0.9, death_penalty_ban = 0.4)
  mock <- model_mock(constitution_rights, beliefs)
  questions <- questions_without_text(toy_constitutions, constitution_rights)
  answers <- ask_models(questions, mock, tempfile(), quiet = TRUE)
  expectations <- compare_expectations(answers, toy_constitutions_coding, constitution_rights)
  plot_expectations(expectations)
}
```
