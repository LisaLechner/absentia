# absentia 0.1.0

First version.

* Describe what to code: `categories()`, with ready-made sets for constitutions
  (`constitution_rights`) and trade agreements (`trade_provisions`, `trade_provision_shares`).
* First test, what the models expect: `questions_without_text()`, `compare_expectations()`,
  `plot_expectations()`.
* Second test, the removal test: `make_removal_test()`, `remove_category()`, `check_removals()`,
  `removal_truth()`, `questions_with_text()`, `test_removals()`, `plot_categories()`.
* Decide: `compare_models()` and `plot_models()` bring both tests together, one row per model.
* Models: `model_ollama()`, `model_anthropic()`, `model_openai()`, `model_function()` and the
  simulated `model_mock()`; resumable runs with `ask_models()`; `read_answers()`,
  `as_answers()` and `estimate_cost()`.
* Example data: `toy_constitutions` and `toy_constitutions_coding`.
