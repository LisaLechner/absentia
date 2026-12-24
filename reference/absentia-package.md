# absentia: check and correct how language models code documents

Before you report a share, a trend or a difference between groups from
documents coded by a language model, check how the model errs and
correct what it gets wrong. The package reports false presences and
false absences separately, screens models without hand coding, and
corrects shares and group differences with one hand-coded random sample.

## Details

A language model that codes whether a text contains a category can err
in two ways: it can report a category that the text lacks (a false
presence) or miss one that the text contains (a false absence). One
agreement score, such as accuracy, kappa or F1, pools the two and hides
which way the bias goes. The two errors also come from different
features of a text: false presences from passages that name a category
without containing it (near-absences, such as exceptions or promises to
negotiate later), false absences from short obligations buried in
articles on other matters. absentia measures them separately and tests
for each where it arises.

## Words used in this package

- **Category**: anything a document may or may not contain and that you
  want to code, such as a right, a provision or a policy pledge. Defined
  with
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md).

- **False presence** (a false positive): the model says a category is
  there, but the text lacks it. **False absence** (a false negative):
  the model says it is absent, but the text contains it.

- **Discrimination** and **threshold**: from signal detection theory.
  Discrimination says how well a model tells present from absent; the
  threshold says which way it leans. A change of the prompt that trades
  one error for the other moves the threshold, not discrimination.

- **Near-absence**: a passage that names a category without containing
  it. Planted by
  [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md),
  it gives a test of false presences that needs no hand coding.

- **Removal test**: documents from which the article on one category has
  been deleted, so the category is absent by construction.

- **Expectation**: how likely a model thinks a category is in a
  document, judged from a short description without the text. Where
  expectations leak into the coding, false presences are most frequent
  where the category is common.

## Workflow

- **Set up.** Describe what you want to code with
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md),
  or start from
  [constitution_rights](https://lisalechner.github.io/absentia/reference/constitution_rights.md)
  or
  [trade_provisions](https://lisalechner.github.io/absentia/reference/trade_provisions.md).
  Choose models
  ([`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md),
  [`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md),
  [`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md),
  [`model_function()`](https://lisalechner.github.io/absentia/reference/models.md);
  [`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)),
  check that each answers with
  [`check_models()`](https://lisalechner.github.io/absentia/reference/check_models.md),
  and send questions with
  [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md).

- **Step 1 · Screen**, without hand coding:
  [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md)
  and
  [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
  show which models report a category where a text only names it.

- **Step 2 · Measure** both errors on a hand-coded random sample:
  [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md),
  [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md),
  and
  [`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md)
  to see whether one model errs clearly less than another.

- **Step 3 · Correct** the shares with the same sample, within the
  groups you compare:
  [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md),
  [`plot_correction()`](https://lisalechner.github.io/absentia/reference/plot_correction.md);
  [`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_coding.md)
  for the probability that each document contains a category.

- **Extra · Optional**: do a model's expectations leak into its reading?
  [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md),
  [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md),
  [`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md),
  [`compare_models()`](https://lisalechner.github.io/absentia/reference/compare_models.md),
  [`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md),
  [`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md).

## See also

Useful links:

- <https://github.com/LisaLechner/absentia>

- Report bugs at <https://github.com/LisaLechner/absentia/issues>

## Author

**Maintainer**: Lisa Lechner <lisa.lechner@uibk.ac.at> \[copyright
holder\]
