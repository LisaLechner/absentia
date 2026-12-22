# Changelog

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
- Correct:
  [`correct_shares()`](https://lisalechner.github.io/absentia/reference/correct_shares.md)
  and
  [`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_shares.md)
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
