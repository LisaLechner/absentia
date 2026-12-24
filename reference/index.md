# Package index

## Set up · Describe what you want to code

- [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md)
  : Define the categories you want to code
- [`constitution_rights`](https://lisalechner.github.io/absentia/reference/constitution_rights.md)
  : Rights in national constitutions, ready to use
- [`toy_constitutions`](https://lisalechner.github.io/absentia/reference/toy_constitutions.md)
  : Twenty invented constitutions
- [`toy_constitutions_coding`](https://lisalechner.github.io/absentia/reference/toy_constitutions_coding.md)
  : Which invented constitution grants which right
- [`trade_provisions`](https://lisalechner.github.io/absentia/reference/trade_provisions.md)
  : Nine core provisions of trade agreements
- [`trade_provision_shares`](https://lisalechner.github.io/absentia/reference/trade_provision_shares.md)
  : How common the core provisions are in trade agreements

## Set up · Ask the models

- [`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md)
  [`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md)
  [`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md)
  [`model_function()`](https://lisalechner.github.io/absentia/reference/models.md)
  : Choose the models to test
- [`model_mock()`](https://lisalechner.github.io/absentia/reference/model_mock.md)
  : A simulated model with known expectations
- [`check_models()`](https://lisalechner.github.io/absentia/reference/check_models.md)
  : Does each model answer?
- [`questions_with_text()`](https://lisalechner.github.io/absentia/reference/questions_with_text.md)
  : Questions with the text: what does the model report?
- [`questions_without_text()`](https://lisalechner.github.io/absentia/reference/questions_without_text.md)
  : Questions without the text: what does the model expect?
- [`estimate_cost()`](https://lisalechner.github.io/absentia/reference/estimate_cost.md)
  : How big is a run? Calls, tokens and cost before you start
- [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
  : Send the questions to the models
- [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md)
  : Read the answers into a table
- [`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md)
  : Use answers collected with other tools

## Step 1 · Screen: who is fooled by a mention? (no hand coding)

- [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md)
  : Plant near-absences: a test that needs no hand coding
- [`near_absence_truth()`](https://lisalechner.github.io/absentia/reference/near_absence_truth.md)
  : The answer key of a near-absence test

## Step 2 · Measure both errors on a hand-coded random sample

- [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
  : The two errors of a model, with intervals
- [`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md)
  : Compare the errors of models on the same documents
- [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md)
  : Plot the two errors of each model

## Step 3 · Correct the shares, within the groups you compare

- [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md)
  : Correct a model's shares with a hand-coded random sample
- [`plot_correction()`](https://lisalechner.github.io/absentia/reference/plot_correction.md)
  : Draw the model's shares next to the corrected ones
- [`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_coding.md)
  : The probability that each document contains a category, from a
  hand-coded sample

## Extra · Optional: do expectations leak into the reading?

- [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md)
  : Build a removal test from your documents
- [`remove_category()`](https://lisalechner.github.io/absentia/reference/remove_category.md)
  : Remove one category from a text
- [`check_removals()`](https://lisalechner.github.io/absentia/reference/check_removals.md)
  : Check the edits before you use them
- [`removal_truth()`](https://lisalechner.github.io/absentia/reference/removal_truth.md)
  : The answer key of a removal test
- [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md)
  : Test whether expectations change what the models report
- [`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md)
  : Compare what the models expect with what the documents contain
- [`compare_models()`](https://lisalechner.github.io/absentia/reference/compare_models.md)
  : Compare the models: which one to choose?
- [`plot_expectations()`](https://lisalechner.github.io/absentia/reference/plot_expectations.md)
  : Plot what each model expects, before reading
- [`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md)
  : Plot which model works best for each category
- [`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md)
  : Plot which model to choose

## Figures

- [`theme_absentia()`](https://lisalechner.github.io/absentia/reference/theme_absentia.md)
  : A quiet theme for the figures
