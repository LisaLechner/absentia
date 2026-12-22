# absentia 0.2.0

* `two_errors()` and `make_near_absence_test()` no longer change the random seed of the session.

* The figures were redrawn: `plot_two_errors()` shows each model's two errors on one scale,
  joined by a bar whose length shows how far the model leans to one side; `plot_expectations()`
  draws a line from the true share to each model's expectation; all figures share the same panel
  titles, drop the built-in title, scale both panels to the data (from zero, the same in both),
  and keep the legend close to the panels.

* New `two_errors()`: false presences and false absences, discrimination (d') and threshold, each
  with a 95% interval from bootstrap draws of documents, per model or per model and category.
* New `correct_with_sample()`: corrects the share of documents with each category with a
  hand-coded random sample, using both errors (difference estimator, unbiased under random
  sampling), with intervals for the corrected share and for the sample alone.
* New `plot_two_errors()`: both errors per model or per category, on one scale, with intervals.
* New `make_near_absence_test()` and `near_absence_truth()`: plant passages that name a category
  without containing it (a statement of importance, a promise for later, an exception), so that
  false presences can be measured without any hand coding.
* The README and the package description follow the five steps of the accompanying paper.
* README figures are drawn at 300 dpi.

# absentia 0.1.0

First version.

* Describe what to code: `categories()`, with ready-made sets for constitutions
  (`constitution_rights`) and trade agreements (`trade_provisions`, `trade_provision_shares`).
* First test, what the models expect: `questions_without_text()`, `compare_expectations()`,
  `plot_expectations()`.
* Second test, the removal test: `make_removal_test()`, `remove_category()`, `check_removals()`,
  `removal_truth()`, `questions_with_text()`, `test_removals()`, `plot_categories()`.
* Decide: `compare_models()` and `plot_models()` bring both tests together, one row per model.
* Correct: `correct_shares()` and `correct_coding()` use the test's error rates to correct a
  model's coding of all documents, by category and by what the model expected.
* Models: `model_ollama()`, `model_anthropic()`, `model_openai()`, `model_function()` and the
  simulated `model_mock()`; `check_models()` tells whether each model answers, and if not, why;
  `vignette("setup")` explains how to install a local model or get an API key.
* Runs: `ask_models()` saves every answer as it arrives, resumes where a run stopped, and stops
  after one call if a model cannot be reached; `read_answers()`, `as_answers()` and
  `estimate_cost()`.
* Example data: `toy_constitutions` and `toy_constitutions_coding`.
