# Test whether expectations change what the models report

This is the second test. The models read documents whose answers are
known, usually the edited copies of a removal test, in which a category
has been deleted. Two kinds of error are counted:

## Usage

``` r
test_removals(
  answers,
  truth,
  threshold = 50,
  sources = c("removed", "heading found")
)
```

## Arguments

- answers:

  Output of
  [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md)
  or
  [`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md),
  with answers to questions with text and, about the same documents,
  without text.

- truth:

  Which categories each text contains: usually
  [`removal_truth()`](https://lisalechner.github.io/absentia/reference/removal_truth.md);
  or a coding of unedited documents with the columns `doc`, `category`
  and `present`.

- threshold:

  A model "expected" a category in a document if its mean probability
  without text was at least this many percent.

- sources:

  For a
  [`removal_truth()`](https://lisalechner.github.io/absentia/reference/removal_truth.md)
  key: which answers to trust. By default the edited texts (`"removed"`)
  and the categories whose article was found (`"heading found"`). Add
  `"no heading"` to also count categories that were absent from a
  document by its headings.

## Value

A list of class `absentia_removals` with these tables:

- `error_rates`: for each model, the share of false presences
  (`false_presence_pct`, among texts where a category is absent) and of
  false absences (`false_absence_pct`, among texts where it is present);

- `by_category`: for each model and category, how strongly the model
  expected the category in the texts where it is absent (`expected_pct`,
  its mean probability without the text), how often it reported the
  category there anyway (`false_presence_pct`), how often it missed the
  category where it is present (`false_absence_pct`), and the false
  presences separately for the documents where it had expected the
  category and where it had not;

- `leak`: for each model, the summary of that comparison.
  `extra_errors_when_expected` is the difference in false presences
  (percentage points), expected minus not expected, averaged over the
  categories that have documents of both kinds. `odds_ratio` (with a 95%
  interval) comes from a logistic regression with category and wording
  fixed effects, with standard errors clustered by document if the
  'sandwich' package is installed. `errors_follow_expectations` is the
  correlation, across categories, between how strongly a category is
  expected and how often it is falsely reported. Expectations do not
  leak if these are 0, 1 and 0;

- `by_mentions`: false presences with mentions kept and removed, if both
  were tested;

- `data`: the answers behind the tables.

## Details

- a **false presence**: the model says a category is there, but the text
  lacks it;

- a **false absence**: the model says a category is absent, but the text
  contains it.

The key question is whether false presences follow the model's
expectations: does the model report a removed category more often in
documents where, without the text, it had expected it? If so, its
expectations leak into its coding, and it will say absent categories are
there, most of all where they are common. Comparisons are made within
each category, so that a category that is both often expected and hard
to read cannot produce the result on its own.

## See also

[`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md)
for what the models expect,
[`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md)
and
[`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md)
for the figures.

## Examples

``` r
beliefs <- c(free_expression = 0.95, right_to_vote = 0.9, death_penalty_ban = 0.4)
mock <- model_mock(constitution_rights, beliefs, leak = 0.6)
test <- make_removal_test(toy_constitutions, constitution_rights)
questions <- dplyr::bind_rows(
  questions_without_text(toy_constitutions, constitution_rights),
  questions_with_text(test, constitution_rights, "a national constitution")
)
answers <- ask_models(questions, mock, tempfile(), quiet = TRUE)
test_removals(answers, removal_truth(test))
#> ── What the models report, when the answer is known ──────────────────────────── 
#>  model false_presence_pct n_absent false_absence_pct n_present
#>   mock               38.1      194               3.1       194
#>   false_presence_pct  says a category is there, but the text lacks it
#>   false_absence_pct   says a category is absent, but the text contains it
#> 
#> False presences (%) by what the model expected without the text:
#>  model              category expected_pct false_presence_pct n_absent
#>   mock     death_penalty_ban         49.0               35.7       14
#>   mock           environment         47.8               25.0       24
#>   mock       free_expression         93.3               66.7       36
#>   mock            free_press         51.0               22.7       22
#>   mock judicial_independence         49.8               35.3       34
#>   mock    right_to_education         55.4               26.7       30
#>   mock         right_to_vote         88.9               41.2       34
#>  false_absence_pct n_present n_not_expected false_presence_not_expected
#>                7.1        14              8                        37.5
#>                0.0        24             10                        20.0
#>                2.8        36              0                          NA
#>                9.1        22              8                         0.0
#>                0.0        34             18                        38.9
#>                6.7        30              6                         0.0
#>                0.0        34              0                          NA
#>  n_expected false_presence_expected
#>           6                    33.3
#>          14                    28.6
#>          36                    66.7
#>          14                    35.7
#>          16                    31.2
#>          24                    33.3
#>          34                    41.2
#> 
#> Do expectations leak into the coding?
#>  model n_answers categories_compared extra_errors_when_expected
#>   mock       194                   5                      13.49
#>  errors_follow_expectations odds_ratio odds_ratio_low odds_ratio_high
#>                        0.82       1.78           0.88            3.58
#>  clustered_se
#>          TRUE
#>   extra_errors_when_expected  more false presences where it was expected (points; 0 = none)
#>   odds_ratio                  the same comparison as an odds ratio (1 = none)
#>   errors_follow_expectations  correlation across categories (0 = none)
```
