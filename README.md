# absentia

<!-- badges: start -->
[![R-CMD-check](https://github.com/LisaLechner/absentia/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/LisaLechner/absentia/actions/workflows/R-CMD-check.yaml)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.md)
<!-- badges: end -->

**Check what a language model presumes before it reads.**

Ask a language model whether a document contains something, and it tends to answer from what
documents of that kind usually contain. Where a provision is common, the model claims it even when
the text lacks it: absence is disguised exactly where presence is expected.

absentia measures this with little data and little compute, for any model you choose.

| | What it asks | What you need | Cost |
|---|---|---|---|
| **Step 0: presumption profile** | Without any text: how likely is each provision in this document? | 20–30 document descriptions and the true shares (yours or a reference) | about 100 short calls: minutes locally, cents through an API |
| **Step 1: disguise test** | With the text, after one provision was removed: does the model still claim it, most of all where it expected it? | 10–20 documents, no coding by hand | a few hundred calls; with excerpts, about an hour locally |

Step 0 tells you whether a model **knows** what is usual. Step 1 tells you whether that knowledge
**leaks** into reading. They are not the same: a model can guess the frequencies almost perfectly
and still read badly. For finding absences, the leak is what matters.

## Installation

absentia is not on CRAN yet. Install the development version from GitHub:

```r
# install.packages("pak")
pak::pak("LisaLechner/absentia")
```

or, with remotes:

```r
# install.packages("remotes")
remotes::install_github("LisaLechner/absentia")
```

R 4.1 or newer is needed. The figures need ggplot2 (`install.packages("ggplot2")`); clustered
standard errors in the disguise test use sandwich if it is installed. To use local models, install
[Ollama](https://ollama.com) and pull a model (`ollama pull gemma4:26b`). For API models, put the
key in `~/.Renviron` (for example `ANTHROPIC_API_KEY=...`) and restart R.

## Example

The package ships with six invented trade agreements and a simulated model, so this runs as is:

```r
library(absentia)

# a simulated model that knows how common each provision is, and lets it leak into reading
priors <- setNames(desta_core_shares$share / 100, desta_core_shares$provision)
model <- model_mock(desta_core, priors, leak = 0.6, label = "simulated")

ab <- ablate_docs(toy_agreements, desta_core)        # remove each provision once: truth by construction
items <- dplyr::bind_rows(
  expectation_items(toy_agreements, desta_core),     # step 0: without text
  reading_items(ab, desta_core, "a trade agreement") # step 1: with text
)
estimate_load(items, model)                          # calls and tokens before sending anything

answers <- ask_models(items, model, "answers.jsonl") # resumable; every call recorded

presumption_profile(answers, desta_core_shares, desta_core)
disguise_test(answers, ablation_truth(ab))
plot_presumptions(presumption_profile(answers, desta_core_shares, desta_core))
```

For real models, replace the model line, for example:

```r
models <- list(
  model_ollama("gemma4:26b", num_ctx = 65536, label = "Gemma 4 26B"),        # local
  model_anthropic("claude-sonnet-5-5", label = "Claude Sonnet 5.5"),
  model_openai("gpt-6-luna", temperature = NULL, max_tokens_field = "max_completion_tokens",
               label = "GPT-6 Luna"),
  model_openai("mistralai/mistral-large", label = "Mistral Large",            # via OpenRouter
               base_url = "https://openrouter.ai/api/v1", api_key = Sys.getenv("OPENROUTER_API_KEY")),
  model_function(function(system, prompt) my_own_call(system, prompt), label = "My model")
)
```

Model names are examples; use whatever your provider lists. `vignette("own-models")` walks through
a real run with your own documents and provisions.

## What you get

* **Bias**: does the model expect provisions more often than they occur (percentage points)?
* **Error** and **ranking**: how close are its expectations, and does it know which provisions are common?
* **Placebo and wording checks**: yes to provisions no document has, and disagreement between
  "contains" and "lacks", separate a presumption from plain agreement with the question.
* **False presence and false absence** with text.
* **Leak**: within the same provision, how much more often the model claims an absent provision
  where it expected it (difference in percentage points; odds ratio with document-clustered errors).
* **Mentions**: `ablate_docs(mentions = c("keep", "remove"))` also removes every sentence naming the
  provision, which separates "documents like this have it" from "the text names it".

## How the deletion test creates the truth

`ablate()` splits a document at its article (or chapter) headings, removes the units whose title
matches the provision, renumbers the rest and the references to them, and drops sentences that
referred to a removed article. In the edited text the provision is absent by construction, so no
one has to code anything. The edit is mechanical: read `ablation_report()` before sending.

## Good practice

* **Confidential documents go to local models only.** `ask_models()` sends exactly the prompts you
  give it to exactly the models you list. Keys are read from the environment and never written to
  the answer file.
* **Keep the answer file.** It records, for every call, the answer, the model's settings,
  the system prompt, tokens, time and the package version.
* **Check the context window.** Ollama silently cuts prompts longer than `num_ctx`; `ask_models()`
  warns when the longest prompt does not fit.

## Citation

```r
citation("absentia")
```

Lechner, Lisa (2026). *I Didn't Say It, but You Said I Said It: Do Language Models Disguise Absence?*
Working paper.

## Contributing

Bug reports and pull requests are welcome; see [CONTRIBUTING](.github/CONTRIBUTING.md). Please note
that this project is released with a [Contributor Code of Conduct](CODE_OF_CONDUCT.md). By
contributing to this project, you agree to abide by its terms.
