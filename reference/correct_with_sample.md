# Correct a model's shares with a hand-coded random sample

The last step of a check: code a random sample of your documents by
hand, and use it to correct the share of documents that the model says
contain each category. Two estimators are available, both unbiased
whatever errors the model makes, as long as the sample is a simple
random sample of the coded documents:

## Usage

``` r
correct_with_sample(
  coding,
  truth,
  by = NULL,
  split = c("answer", "none"),
  level = 0.95
)
```

## Arguments

- coding:

  The model's answers for all your documents, from
  [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md)
  or
  [`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md).
  Only answers with the text count; several answers per document and
  category (both wordings, repetitions) are averaged. Edited test copies
  (`version`) must be removed first.

- truth:

  The hand coding of a random sample of these documents: a data frame
  with `doc`, `category` and `present` (`TRUE` or `FALSE`).

- by:

  `NULL`, or a data frame with `doc` and `group` that assigns every
  coded document to a group: the correction is then made within each
  group.

- split:

  `"answer"` (default) for post-stratification on the model's answer,
  `"none"` for the difference estimator (a document counts as called
  present where at least half of its answers say so).

- level:

  Confidence level of the intervals.

## Value

A tibble with one row per model and category (and group): `n_docs`
(documents coded by the model), `n_sample`, `n_disagree` (sampled
documents where model and hand coding disagree), `model_pct` (the
model's share, uncorrected), `sample_pct` (the share in the hand-coded
sample alone), `corrected_pct`, each estimate with `_low` and `_high`,
`corrected_se` (percentage points), the model's `false_presence_pct` and
`false_absence_pct` in the sample, and `method`. With two groups, rows
whose `group` reads "B minus A" give the difference of the corrected
shares, with its interval.

## Details

- `split = "answer"`, the default (post-stratification on the model's
  answer; Tenenbein 1970), takes, among the sampled documents the model
  calls present, the share that is really present, and the same among
  those it calls absent, and weights the two by how many documents of
  the corpus the model puts in each. It needs no estimate of the two
  error rates and is usually more precise when the model errs more often
  in one direction. A sample stratified on the model's answer is also
  valid with it, because the corpus counts of each answer are known. It
  needs sampled documents of both answers; where one is missing, the row
  falls back to the difference estimator (column `method`).

- `split = "none"` (the difference estimator) adds the model's average
  error in the sample to its share in all documents: \$\$\hat{p} =
  \bar{s}\_{\mathrm{all}} + \overline{(t - s)}\_{\mathrm{sample}}\$\$
  where \\s\\ is what the model says and \\t\\ the hand coding. False
  presences pull the share up, false absences pull it down, and only
  their balance in the sample is subtracted.

To compare groups (eras, regions, types of agreement), pass `by`: each
group is corrected on its own, because a model's errors can differ
between groups, and pooled corrections then create or hide differences.
With two groups, a further row gives the difference between them (the
second group minus the first, in the order of the factor levels of
`group`, or of first appearance). The sample must contain documents from
every group; a sample stratified by group is fine.

A corrected share is about the whole corpus. Which documents contain a
category is still the model's guess: for analyses at the level of
documents, such as regressions, use design-based supervised learning (R
package 'dsl') with the same sample.

## Intervals

Intervals are for the share in the coded corpus, with the
finite-population correction (a sample of all documents has no sampling
error) and the t distribution. A sample in which the model never
disagrees with the hand coding would give an interval of width zero,
although a larger sample could contain disagreements; this happens
easily for rare categories. The standard error is therefore never
smaller than that of an Agresti-Coull estimate of the share of
disagreements (for `split = "answer"`: of the share present within each
answer). The interval of the sample alone is a Wilson interval. In
simulations with 20 to 100 hand-coded documents (`data-raw/coverage.R`),
the intervals contain the true share in at least 93 per cent of samples
in every setting. They are not always narrower than those of the sample
alone: 50 documents cannot rule out that a model disagrees with the hand
coding in about 5 per cent of documents, so for categories in fewer than
about 5 per cent of documents the corrected interval can be wider than
that of the sample alone (up to about twice as wide for the difference
estimator). The point estimate `corrected_pct` is not cut at 0 or 100,
so that it stays unbiased; only the interval bounds are.

## References

Agresti, A., and Coull, B. A. (1998). Approximate is better than "exact"
for interval estimation of binomial proportions. The American
Statistician, 52(2), 119-126.

Tenenbein, A. (1970). A double sampling scheme for estimating from
binomial data with misclassifications. Journal of the American
Statistical Association, 65(331), 1350-1361.

Wilson, E. B. (1927). Probable inference, the law of succession, and
statistical inference. Journal of the American Statistical Association,
22(158), 209-212.

## See also

[`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
and
[`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md)
to choose the model first;
[`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_coding.md)
for the probability that each document contains a category.

## Examples

``` r
reads <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5),
                    leak = 0.3, label = "Mock")
coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                     reads, tempfile(fileext = ".jsonl"), quiet = TRUE)
set.seed(2)
sample_docs <- sample(toy_constitutions$id, 10)
hand <- toy_constitutions_coding[toy_constitutions_coding$doc %in% sample_docs, ]
correct_with_sample(coding, hand)
#> No sampled document for 1 model-category-group combination: left out.
#> # A tibble: 7 × 16
#>   model category      n_docs n_sample n_disagree model_pct sample_pct sample_low
#>   <chr> <chr>          <int>    <int>      <int>     <dbl>      <dbl>      <dbl>
#> 1 Mock  death_penalt…     20       10          3      55           20       9.60
#> 2 Mock  environment       20       10          0      57.5         60      39.2 
#> 3 Mock  free_express…     20       10          2      87.5         90      67.9 
#> 4 Mock  free_press        20       10          2      65           50      30.9 
#> 5 Mock  judicial_ind…     20       10          1      85           80      57.5 
#> 6 Mock  right_to_edu…     20       10          1      77.5         60      39.2 
#> 7 Mock  right_to_vote     20       10          1      85           80      57.5 
#> # ℹ 8 more variables: sample_high <dbl>, corrected_pct <dbl>,
#> #   corrected_low <dbl>, corrected_high <dbl>, corrected_se <dbl>,
#> #   false_presence_pct <dbl>, false_absence_pct <dbl>, method <chr>
correct_with_sample(coding, hand, split = "answer")
#> No sampled document for 1 model-category-group combination: left out.
#> # A tibble: 7 × 16
#>   model category      n_docs n_sample n_disagree model_pct sample_pct sample_low
#>   <chr> <chr>          <int>    <int>      <int>     <dbl>      <dbl>      <dbl>
#> 1 Mock  death_penalt…     20       10          3      55           20       9.60
#> 2 Mock  environment       20       10          0      57.5         60      39.2 
#> 3 Mock  free_express…     20       10          2      87.5         90      67.9 
#> 4 Mock  free_press        20       10          2      65           50      30.9 
#> 5 Mock  judicial_ind…     20       10          1      85           80      57.5 
#> 6 Mock  right_to_edu…     20       10          1      77.5         60      39.2 
#> 7 Mock  right_to_vote     20       10          1      85           80      57.5 
#> # ℹ 8 more variables: sample_high <dbl>, corrected_pct <dbl>,
#> #   corrected_low <dbl>, corrected_high <dbl>, corrected_se <dbl>,
#> #   false_presence_pct <dbl>, false_absence_pct <dbl>, method <chr>

# within two groups of documents, with the difference between them
groups <- data.frame(doc = toy_constitutions$id,
                     group = ifelse(seq_along(toy_constitutions$id) <= 10, "early", "late"))
correct_with_sample(coding, hand, by = groups)
#> No sampled document for 2 model-category-group combinations: left out.
#> # A tibble: 21 × 17
#>    model category          group n_docs n_sample n_disagree model_pct sample_pct
#>    <chr> <chr>             <chr>  <int>    <int>      <int>     <dbl>      <dbl>
#>  1 Mock  death_penalty_ban early     10        5          2     50             0
#>  2 Mock  death_penalty_ban late      10        5          1     60            40
#>  3 Mock  death_penalty_ban late…     20       10          3     10            40
#>  4 Mock  environment       early     10        5          0     60            60
#>  5 Mock  environment       late      10        5          0     55            60
#>  6 Mock  environment       late…     20       10          0     -5.00          0
#>  7 Mock  free_expression   early     10        5          1     90            80
#>  8 Mock  free_expression   late      10        5          1     85           100
#>  9 Mock  free_expression   late…     20       10          2     -5            20
#> 10 Mock  free_press        early     10        5          1     65            40
#> # ℹ 11 more rows
#> # ℹ 9 more variables: sample_low <dbl>, sample_high <dbl>, corrected_pct <dbl>,
#> #   corrected_low <dbl>, corrected_high <dbl>, corrected_se <dbl>,
#> #   false_presence_pct <dbl>, false_absence_pct <dbl>, method <chr>
```
