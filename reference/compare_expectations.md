# Compare what the models expect with what the documents contain

This is the first test: before a model reads anything, what does it
assume? For each model and category, it compares the share of documents
the model expects to contain the category (from the questions without
text) with the share that actually does.

## Usage

``` r
compare_expectations(answers, truth, categories = NULL)
```

## Arguments

- answers:

  Output of
  [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md)
  or
  [`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md);
  the answers without text are used.

- truth:

  How often each category really occurs. One of:

  - a coding of the same documents, with columns `doc`, `category` and
    `present` (as in
    [toy_constitutions_coding](https://lisalechner.github.io/absentia/reference/toy_constitutions_coding.md));

  - the answer key of a removal test,
    [`removal_truth()`](https://lisalechner.github.io/absentia/reference/removal_truth.md),
    which codes presence by headings;

  - known shares in a population your documents are drawn from, with
    columns `category` and `share` in percent (as in
    [trade_provision_shares](https://lisalechner.github.io/absentia/reference/trade_provision_shares.md)).

  Placebo categories count as never present.

- categories:

  Output of
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md),
  to identify placebo categories.

## Value

A list of class `absentia_expectations` with two tables:

- `by_category`: for each model and category, the `true_share` (%), the
  `expected_share` (the model's mean probability, %), the share of
  `claims_present` answers (%), and the `gap` between expected and true
  share (percentage points);

- `by_model`: for each model, the `bias` (mean gap: above zero, the
  model expects categories more often than they occur), the
  `mean_abs_error` (mean distance from the true shares), the
  `rank_correlation` (does the model know which categories are common
  and which rare?), `placebo_yes_pct` (yes answers to placebo
  categories) and `wording_agreement_pct` (how often the "contains" and
  "lacks" questions lead to the same claim).

## Details

A model that expects too much is not necessarily a bad coder; what
matters is whether its expectations change what it reports when it
reads, which
[`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md)
measures. But the comparison shows how strong and how accurate each
model's assumptions are, and two checks flag models that simply agree
with questions: yes answers to placebo categories, and answers that
change with the wording ("contains" or "lacks").

## See also

[`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md)
for the second test,
[`plot_expectations()`](https://lisalechner.github.io/absentia/reference/plot_expectations.md)
for the figure.

## Examples

``` r
beliefs <- c(free_expression = 0.95, right_to_vote = 0.9, death_penalty_ban = 0.4)
mock <- model_mock(constitution_rights, beliefs)
questions <- questions_without_text(toy_constitutions, constitution_rights)
answers <- ask_models(questions, mock, tempfile(), quiet = TRUE)
compare_expectations(answers, toy_constitutions_coding, constitution_rights)
#> ── What the models expect, before reading ────────────────────────────────────── 
#>  model bias mean_abs_error rank_correlation placebo_yes_pct
#>   mock   -9           13.1              0.8            56.2
#>  wording_agreement_pct
#>                   57.8
#>   bias: expected minus true share, averaged over categories, in
#>   percentage points (above 0: expects categories more often than they
#>   occur). mean_abs_error: average distance from the true shares.
#>   rank_correlation: does the model know which categories are common (1
#>   = perfect order)? placebo_yes_pct: yes to categories that no document
#>   contains. wording_agreement_pct: same claim whether asked 'contains'
#>   or 'lacks'.
#> 
#> By category (shares in %):
#>  model              category true_share expected_share   gap n_answers
#>   mock     death_penalty_ban         35           42.0   7.0        80
#>   mock           environment         60           45.4 -14.6        80
#>   mock       free_expression         90           93.7   3.7        80
#>   mock            free_press         55           49.7  -5.3        80
#>   mock judicial_independence         85           49.0 -36.0        80
#>   mock    right_to_education         75           53.6 -21.4        80
#>   mock         right_to_vote         85           88.9   3.9        80
#>   mock          space_travel          0           51.9  51.9        80
```
