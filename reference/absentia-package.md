# absentia: false positives and false negatives in language model coding

Tools to check how large language models err when they code whether
documents contain a category, such as a provision in a treaty, a right
in a constitution or a pledge in a party manifesto. The package reports
false positives and false negatives separately, tests for false
positives without hand coding, and corrects estimated shares for the
errors that remain.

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

1.  Describe what you want to code:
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
    [`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
    shows how), check that each answers with
    [`check_models()`](https://lisalechner.github.io/absentia/reference/check_models.md),
    and send questions with
    [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md).

2.  Screen the models without hand coding:
    [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md)
    and
    [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
    show which models report a category where a text only names it.

3.  Measure both errors on a hand-coded random sample:
    [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md),
    [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md),
    and
    [`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md)
    to see whether one model errs clearly less than another. Optionally,
    test whether expectations leak into the coding:
    [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md),
    [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md),
    [`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md),
    [`compare_models()`](https://lisalechner.github.io/absentia/reference/compare_models.md),
    [`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md),
    [`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md).

4.  Code all documents with the chosen model and correct the shares with
    the same hand-coded sample, within the groups you compare:
    [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md);
    [`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_coding.md)
    for the probability that each document contains a category. The
    tests choose the model; only the hand-coded sample says how often it
    errs in your documents.

## See also

Useful links:

- <https://github.com/LisaLechner/absentia>

- Report bugs at <https://github.com/LisaLechner/absentia/issues>

## Author

**Maintainer**: Lisa Lechner <lisa.lechner@uibk.ac.at> \[copyright
holder\]
