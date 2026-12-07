# absentia: check what a language model assumes before it codes your texts

When we code texts with a language model, we rarely ask what the model
already believes about documents of this kind. Models trained on many
constitutions "know" that nearly all guarantee freedom of expression,
and may report that guarantee in a constitution that lacks it. absentia
tests for this before your main coding run, so you can choose models on
evidence and leave out those whose expectations leak into their coding.

## Words used in this package

- **Category**: anything a document may or may not contain and that you
  want to code, such as a right, a provision or a policy pledge. Defined
  with
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md).

- **Expectation**: how likely a model thinks a category is in a
  document, judged from a short description of the document, without its
  text. When expectations rather than the text decide a model's answer,
  the model presumes what documents of this kind usually contain.

- **Removal test**: documents in which the article on one category has
  been deleted, so the category is absent by construction and no hand
  coding is needed.

- **False presence**: the model says a category is there, but the text
  lacks it. **False absence**: the model says a category is absent, but
  the text contains it.

- **Leak**: false presences are more frequent where the model expected
  the category. A model whose expectations leak says absent categories
  are there, most often where they are common.

## Workflow

1.  Describe what you want to code:
    [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md),
    or start from
    [constitution_rights](https://lisalechner.github.io/absentia/reference/constitution_rights.md).

2.  Build the questions:
    [`questions_without_text()`](https://lisalechner.github.io/absentia/reference/questions_without_text.md)
    for the expectations;
    [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md)
    and
    [`questions_with_text()`](https://lisalechner.github.io/absentia/reference/questions_with_text.md)
    for the removal test. Check the edits with
    [`check_removals()`](https://lisalechner.github.io/absentia/reference/check_removals.md)
    and the size of the run with
    [`estimate_cost()`](https://lisalechner.github.io/absentia/reference/estimate_cost.md).

3.  Choose models
    ([`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md),
    [`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md),
    [`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md),
    [`model_function()`](https://lisalechner.github.io/absentia/reference/models.md);
    [`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
    shows how to set them up), check that each answers with
    [`check_models()`](https://lisalechner.github.io/absentia/reference/check_models.md),
    and send the questions with
    [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md).

4.  Compare:
    [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md)
    counts each model's wrong answers, shown per category by
    [`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md)
    and per model by
    [`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md);
    [`compare_models()`](https://lisalechner.github.io/absentia/reference/compare_models.md)
    gives the table.

5.  Explain:
    [`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md)
    and
    [`plot_expectations()`](https://lisalechner.github.io/absentia/reference/plot_expectations.md)
    show what each model expects, which is where its wrong answers come
    from.

6.  Correct: after coding all your documents with the chosen model,
    [`correct_shares()`](https://lisalechner.github.io/absentia/reference/correct_shares.md)
    and
    [`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_shares.md)
    correct its coding with the error rates from the test.

## See also

Useful links:

- <https://github.com/LisaLechner/absentia>

- Report bugs at <https://github.com/LisaLechner/absentia/issues>

## Author

**Maintainer**: Lisa Lechner <lisa.lechner@uibk.ac.at> \[copyright
holder\]
