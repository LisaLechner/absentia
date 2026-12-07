# Changelog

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
