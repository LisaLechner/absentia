# Changelog

## absentia 0.3.0

### Breaking changes

- `correct_shares()` is removed. It corrected with the Rogan-Gladen
  formula and error rates from a planted test, which need not hold in
  real texts: a model can fail a planted test far more or less often
  than it errs in your documents. All corrections now use a hand-coded
  random sample of your own documents.
- `correct_coding(coding, truth)` now takes a hand-coded sample and
  gives, for each document, the share of sampled documents with the same
  answer of the model that contain the category; sampled documents keep
  their hand coding. Its output columns are `claims_present`,
  `prob_present` and `hand_coded`.
- [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md):
  the argument `sample_truth` is now `truth`, as in
  [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md).
- [`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md)
  (new in 0.3.0 development versions): the interval columns are
  `difference_low` and `difference_high`, and `clear` is now
  `excludes_zero`.
- [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md)
  now post-stratifies on the model’s answer by default
  (`split = "answer"`); pass `split = "none"` for the difference
  estimator. `corrected_pct` is no longer cut at 0 and 100, which biased
  shares near the edges; only the interval bounds are.
- [`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md):
  `excludes_zero` is `NA` where the interval has width zero.
- The corrections refuse codings that contain edited test copies of a
  document (`version`), which were silently averaged with the original.

### New features

- The workflow has three steps and an optional extra: screen (no hand
  coding), measure both errors, and correct; the README, the package
  overview and the reference index follow it, and the source files are
  named after it (`step1-screen.R`, `step2-two-errors.R`,
  `step3-correct.R`, `extra-*.R`).
- [`plot_correction()`](https://lisalechner.github.io/absentia/reference/plot_correction.md)
  draws the shares a model reports next to the corrected ones, or the
  corrected difference between two groups (`show = "difference"`), and
  marks a known true share.
- [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md)
  now draws the two errors in two panels on one scale, so each interval
  belongs to one dot.
- [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md)
  corrects within groups (`by`, a data frame of `doc` and `group`) and,
  with two groups, gives their difference with its interval. A model’s
  errors can differ between groups and then create or hide a difference;
  corrections within groups remove this.
- `correct_with_sample(split = "answer")`: post-stratification on the
  model’s answer (Tenenbein 1970), often more precise than the
  difference estimator.
- New
  [`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md):
  differences between models in both errors, discrimination and
  threshold, on the documents both answered, with paired bootstrap
  intervals; `against` compares every model with one reference model.
- [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md)
  now also works on documents without numbered articles, such as party
  manifestos: the passage becomes a paragraph of its own.
- [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
  gains `level`, and says when pooled rates mix categories whose shares
  differ widely.

### Better intervals

- [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md):
  the interval of the corrected share uses the t distribution and is
  never narrower than one based on an Agresti-Coull estimate of the
  share of disagreements; the interval of the sample alone is a Wilson
  interval. The intervals of 0.2.0 had width zero when the sample
  contained no disagreement. In simulations (`data-raw/coverage.R`),
  coverage is now at least 93 per cent in every setting (n = 20 to 100),
  against as little as 33 per cent before.
- [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md):
  the intervals of the two errors are never narrower than a Wilson
  interval on the number of document-category pairs; `n_absent` and
  `n_present` now count these pairs, not answers.

### Figures

- Models keep triangles, squares and diamonds in every figure; circles
  are reserved for the two errors in
  [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md),
  and
  [`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md)
  shows categories as grey dots.
- `plot_two_errors(by = "category")` orders categories from the most
  common to the rarest and gives the number of cases behind each rate.

## absentia 0.2.0

- [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
  and
  [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md)
  no longer change the random seed of the session.

- The figures were redrawn:
  [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md)
  shows each model’s two errors on one scale, joined by a bar whose
  length shows how far the model leans to one side;
  [`plot_expectations()`](https://lisalechner.github.io/absentia/reference/plot_expectations.md)
  draws a line from the true share to each model’s expectation; all
  figures share the same panel titles, drop the built-in title, scale
  both panels to the data (from zero, the same in both), and keep the
  legend close to the panels.

- New
  [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md):
  false presences and false absences, discrimination (d’) and threshold,
  each with a 95% interval from bootstrap draws of documents, per model
  or per model and category.

- New
  [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md):
  corrects the share of documents with each category with a hand-coded
  random sample, using both errors (difference estimator, unbiased under
  random sampling), with intervals for the corrected share and for the
  sample alone.

- New
  [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md):
  both errors per model or per category, on one scale, with intervals.

- New
  [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md)
  and
  [`near_absence_truth()`](https://lisalechner.github.io/absentia/reference/near_absence_truth.md):
  plant passages that name a category without containing it (a statement
  of importance, a promise for later, an exception), so that false
  presences can be measured without any hand coding.

- The README and the package description follow the five steps of the
  accompanying paper.

- README figures are drawn at 300 dpi.

## absentia 0.1.0

First version.

- Describe what to code:
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md),
  with ready-made sets for constitutions (`constitution_rights`) and
  trade agreements (`trade_provisions`, `trade_provision_shares`).
- First test, what the models expect:
  [`questions_without_text()`](https://lisalechner.github.io/absentia/reference/questions_without_text.md),
  [`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md),
  [`plot_expectations()`](https://lisalechner.github.io/absentia/reference/plot_expectations.md).
- Second test, the removal test:
  [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md),
  [`remove_category()`](https://lisalechner.github.io/absentia/reference/remove_category.md),
  [`check_removals()`](https://lisalechner.github.io/absentia/reference/check_removals.md),
  [`removal_truth()`](https://lisalechner.github.io/absentia/reference/removal_truth.md),
  [`questions_with_text()`](https://lisalechner.github.io/absentia/reference/questions_with_text.md),
  [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md),
  [`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md).
- Decide:
  [`compare_models()`](https://lisalechner.github.io/absentia/reference/compare_models.md)
  and
  [`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md)
  bring both tests together, one row per model.
- Correct: `correct_shares()` and
  [`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_coding.md)
  use the test’s error rates to correct a model’s coding of all
  documents, by category and by what the model expected.
- Models:
  [`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md),
  [`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md),
  [`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md),
  [`model_function()`](https://lisalechner.github.io/absentia/reference/models.md)
  and the simulated
  [`model_mock()`](https://lisalechner.github.io/absentia/reference/model_mock.md);
  [`check_models()`](https://lisalechner.github.io/absentia/reference/check_models.md)
  tells whether each model answers, and if not, why;
  [`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
  explains how to install a local model or get an API key.
- Runs:
  [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
  saves every answer as it arrives, resumes where a run stopped, and
  stops after one call if a model cannot be reached;
  [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md),
  [`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md)
  and
  [`estimate_cost()`](https://lisalechner.github.io/absentia/reference/estimate_cost.md).
- Example data: `toy_constitutions` and `toy_constitutions_coding`.
