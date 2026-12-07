# absentia: Check What a Language Model Presumes Before It Reads

Language models that are asked whether a document contains something
tend to answer from what documents of that kind usually contain, and so
claim provisions that a text lacks. 'absentia' measures this presumption
with little data and little compute. Step 0 asks a model, without any
text, how likely each provision is in each document and compares the
answers with known shares. Step 1 removes a provision from a few real
documents, so that its absence is known by construction, and tests
whether the model still claims it where it expected it. Works with local
models served by 'Ollama', the 'Claude' API, any 'OpenAI'-compatible
endpoint, or any R function.

## Workflow

1.  Define what to look for:
    [`provisions()`](https://lisalechner.github.io/absentia/reference/provisions.md)
    (or use
    [desta_core](https://lisalechner.github.io/absentia/reference/desta_core.md)).

2.  Step 0, without text:
    [`expectation_items()`](https://lisalechner.github.io/absentia/reference/expectation_items.md).

3.  Step 1, with text:
    [`ablate_docs()`](https://lisalechner.github.io/absentia/reference/ablate_docs.md)
    removes a provision so that its absence is known,
    [`reading_items()`](https://lisalechner.github.io/absentia/reference/reading_items.md)
    builds the questions.

4.  Ask:
    [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
    with models from
    [`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md),
    [`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md),
    [`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md)
    or
    [`model_function()`](https://lisalechner.github.io/absentia/reference/models.md);
    check the size first with
    [`estimate_load()`](https://lisalechner.github.io/absentia/reference/estimate_load.md).

5.  Measure:
    [`presumption_profile()`](https://lisalechner.github.io/absentia/reference/presumption_profile.md)
    and
    [`disguise_test()`](https://lisalechner.github.io/absentia/reference/disguise_test.md).

6.  Show:
    [`plot_presumptions()`](https://lisalechner.github.io/absentia/reference/plot_presumptions.md)
    and
    [`plot_disguise()`](https://lisalechner.github.io/absentia/reference/plot_disguise.md).

## See also

Useful links:

- <https://github.com/LisaLechner/absentia>

- Report bugs at <https://github.com/LisaLechner/absentia/issues>

## Author

**Maintainer**: Lisa Lechner <lisa.lechner@uibk.ac.at> \[copyright
holder\]
