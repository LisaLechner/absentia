# Package index

## Define what to look for

- [`provisions()`](https://lisalechner.github.io/absentia/reference/provisions.md)
  : Define the provisions to check
- [`desta_core`](https://lisalechner.github.io/absentia/reference/desta_core.md)
  : Nine core provisions of trade agreements (and one placebo), ready to
  use
- [`desta_core_shares`](https://lisalechner.github.io/absentia/reference/desta_core_shares.md)
  : True shares of the core provisions in DESTA base treaties
- [`toy_agreements`](https://lisalechner.github.io/absentia/reference/toy_agreements.md)
  : Six invented trade agreements

## Build the questions

- [`expectation_items()`](https://lisalechner.github.io/absentia/reference/expectation_items.md)
  : Questions without text: what does the model expect?
- [`ablate()`](https://lisalechner.github.io/absentia/reference/ablate.md)
  : Remove a provision from a text, so that its absence is known
- [`ablate_docs()`](https://lisalechner.github.io/absentia/reference/ablate_docs.md)
  : Make the documents for a deletion test
- [`ablation_report()`](https://lisalechner.github.io/absentia/reference/ablation_report.md)
  : Check a deletion test before sending it
- [`ablation_truth()`](https://lisalechner.github.io/absentia/reference/ablation_truth.md)
  : Known presence for a deletion test
- [`reading_items()`](https://lisalechner.github.io/absentia/reference/reading_items.md)
  : Questions with text: what does the model read?
- [`estimate_load()`](https://lisalechner.github.io/absentia/reference/estimate_load.md)
  : How big is a run? Calls, tokens and cost before sending anything

## Ask models

- [`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md)
  [`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md)
  [`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md)
  [`model_function()`](https://lisalechner.github.io/absentia/reference/models.md)
  [`model_mock()`](https://lisalechner.github.io/absentia/reference/models.md)
  : Models to ask
- [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
  : Send the questions to one or more models
- [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md)
  : Read the answers into a table
- [`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md)
  : Use answers collected elsewhere

## Measure and show

- [`presumption_profile()`](https://lisalechner.github.io/absentia/reference/presumption_profile.md)
  : Step 0: what does the model expect, and how far is that from the
  truth?
- [`disguise_test()`](https://lisalechner.github.io/absentia/reference/disguise_test.md)
  : Step 1: does the expectation leak into reading?
- [`plot_presumptions()`](https://lisalechner.github.io/absentia/reference/plot_presumptions.md)
  : Plot what the models expect against the truth
- [`plot_disguise()`](https://lisalechner.github.io/absentia/reference/plot_disguise.md)
  : Plot the leak: false presences where the model expected the
  provision and where it did not
- [`theme_absentia()`](https://lisalechner.github.io/absentia/reference/theme_absentia.md)
  : A quiet theme for the plots
