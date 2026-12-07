# absentia

`absentia` is an R package for researchers and analysts who use large
language models (LLMs) to code documents. Use it to test whether a model
reports finding a clause you know is missing, and whether that error is
more common in documents where the model expects to find the clause.

## The problem

Suppose you’re using an LLM to code which trade agreements contain a
dispute settlement clause. The model says an agreement has one. Is that
answer based on the text, or is dispute settlement simply common in
agreements like this?

To check, you can remove the clause from an agreement that has one and
ask the model again. If it still says the clause is there, you’ve caught
a false positive. Repeat the test across agreements and clauses to see
when the model makes this mistake.

## The solution

`absentia` prepares the test documents and prompts, runs the model, and
summarizes the results. It asks two questions.

| Question | What the model sees | What you need |
|----|----|----|
| **What does the model expect to find?** | A short description of each document | Document descriptions, a list of provisions, and observed frequencies if you want to check how well the model’s expectations match the data |
| **What does the model say it found?** | The document text, including versions with a provision removed | Document texts and a way to identify the sections that contain each provision |

You can compare the answers to see whether the model is more likely to
report a missing provision when it expected that same provision from the
description alone.

The examples use trade agreements. The deletion test is designed for
structured texts, such as laws and treaties, where the provisions you
want to test can be identified by section headings.

## Installation

Install the development version from GitHub with R 4.1 or later.

``` r

# install.packages("pak")
pak::pak("LisaLechner/absentia")
```

## Try it with the included data

This example uses six fictional trade agreements and a simulated model.
It runs without a model download or an API key.

``` r

library(absentia)

priors <- setNames(desta_core_shares$share / 100, desta_core_shares$provision)
model <- model_mock(desta_core, priors, leak = 0.6, label = "simulated")

# Make copies of the agreements with one provision removed at a time.
edited <- ablate_docs(toy_agreements, desta_core)

# Ask the model first about descriptions, then about the agreement texts.
items <- dplyr::bind_rows(
  expectation_items(toy_agreements, desta_core),
  reading_items(edited, desta_core, "a trade agreement")
)

estimate_load(items, model)
answers <- ask_models(items, model, "answers.jsonl")

expectations <- presumption_profile(answers, desta_core_shares, desta_core)
expectations
disguise_test(answers, ablation_truth(edited))
```

With `ggplot2` installed, use `plot_presumptions(expectations)` to
visualize the model’s expectations.

## What the results tell you

- [`presumption_profile()`](https://lisalechner.github.io/absentia/reference/presumption_profile.md)
  compares the model’s expectations with observed frequencies. It shows
  whether the model overestimates how often provisions occur and whether
  it correctly ranks common and rare provisions. Checks using provisions
  known to be absent and questions phrased as “contains” or “lacks” help
  you spot a tendency to agree with the prompt.
- [`disguise_test()`](https://lisalechner.github.io/absentia/reference/disguise_test.md)
  reports how often the model says a missing provision is present or
  misses a provision that is present. For the same provision, it also
  compares false-positive rates across documents where the model did and
  did not expect to find it.

## Use your own documents and models

Start with
[`vignette("own-models")`](https://lisalechner.github.io/absentia/articles/own-models.md)
for a walkthrough. You can run a local model through
[Ollama](https://ollama.com), use a hosted model through an API, or
connect a model with
[`model_function()`](https://lisalechner.github.io/absentia/reference/models.md).
For hosted models, set the provider’s API key in `~/.Renviron` and
restart R.

For the deletion test,
[`ablate_docs()`](https://lisalechner.github.io/absentia/reference/ablate_docs.md)
removes sections whose headings match the target provision, renumbers
the remaining sections and references, and drops sentences that refer to
a removed section. Review
[`ablation_report()`](https://lisalechner.github.io/absentia/reference/ablation_report.md)
before running the model. The test depends on the edit actually removing
the provision, so check whether other sections still contain it. You can
also compare versions that keep or remove sentences that name the
provision using the `mentions` argument.

[`estimate_load()`](https://lisalechner.github.io/absentia/reference/estimate_load.md)
estimates calls and tokens before you run the test.
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
records responses and settings in a JSONL file so you can resume the
run. Use a local model for confidential documents and check that the
full prompt fits within the model’s context window.

## Citation

``` r

citation("absentia")
```

Lechner, Lisa (2026). *I Didn’t Say It, but You Said I Said It: Do
Language Models Disguise Absence?* Working paper.

## Contributing

Bug reports and pull requests are welcome. See the [contribution
guide](https://lisalechner.github.io/absentia/CONTRIBUTING.md) and [code
of conduct](https://lisalechner.github.io/absentia/CODE_OF_CONDUCT.md).
