# absentia

`absentia` helps social scientists who use large language models (LLMs)
to code texts, that is, to assign categories to documents such as
constitutions, laws, treaties, party manifestos or speeches. It tests
what a model assumes about your documents before it reads them, and
whether those assumptions end up in its coding. Run it before your main
coding run to see which models you can trust with your categories, and
which ones you can leave out.

## The problem

When we code texts with an LLM, we usually check whether its answers
match a set of hand-coded documents. We rarely ask what the model
already believes about documents of this kind.

But models do have such beliefs. A model has read many constitutions
during training, so it “knows” that almost every constitution guarantees
freedom of expression. Ask it whether a particular constitution does,
and it may answer from that knowledge rather than from the text. When
the guarantee is there, this goes unnoticed: the answer is right either
way. When it is missing, the model reports a right that the constitution
does not grant.

These errors are not random. They occur where a category is common,
where the model expects to find it, and they are hard to catch, because
a false “yes” for a common category looks plausible. Absence is hidden
exactly where presence is expected. A small validation sample can miss
this, especially when most of its documents contain the common
categories.

This is not a hypothetical problem. In our study of 507 trade
agreements, Claude Sonnet 5.5 reported provisions that an agreement did
not contain in about half of the cases where it had expected them, and
in about one in eight cases where it had not.

## What absentia does

`absentia` runs two tests for every model and every category you plan to
code.

1.  **What does the model expect?** The model gets only a short
    description of each document, such as “the constitution of Portugal,
    adopted in 1976”, and says how likely each category is, for example
    a guarantee of press freedom or a ban on the death penalty. You
    compare these expectations with how often the categories actually
    occur. This takes a few hundred short questions and no document
    texts.

2.  **Does the expectation change what it reports?** `absentia` takes a
    few real documents, deletes the article on one category at a time
    (say, the article on press freedom), and renumbers the rest so the
    gap is not visible. In the edited copy, the category is absent by
    construction, so nobody has to code anything by hand. You then ask
    the model about the edited texts. If it still reports the deleted
    category, and does so more often where it expected it, its coding
    follows its expectations rather than the text.

The two tests measure different things. A model can know very well how
common each category is and still read badly. What matters for coding is
whether its expectations leak into its answers.

## Why test first: fewer models, less compute

A full coding run is expensive. Sending hundreds of long documents to
several models can take days on a laptop or cost hundreds of dollars
through an API, and it uses a corresponding amount of energy.

The tests are cheap. The questions about expectations need only short
descriptions: a few hundred of them take minutes on a local model or
cost cents through an API. The removal test needs 20 to 30 documents,
and can send excerpts instead of whole texts. Together, the tests often
tell you enough to drop a model before the main run, for example a model
that reports categories that are not in the text. Every model you drop
saves its share of time, money and energy, and choosing models on
evidence is easier to justify in a methods section than choosing them by
reputation.

## Installation

Install the development version from GitHub. You need R 4.1 or later.

``` r

# install.packages("pak")
pak::pak("LisaLechner/absentia")
```

For the figures, also install `ggplot2`. To run models on your own
computer, install [Ollama](https://ollama.com). For hosted models, put
the provider’s API key in `~/.Renviron` (for example
`ANTHROPIC_API_KEY=...`) and restart R.

## Try it with the included data

This example uses twenty invented constitutions and a simulated model
that behaves like the problem described above: it believes what most of
us believe about constitutions, and those beliefs leak into its reading.
It runs without a model download or an API key.

``` r

library(absentia)

toy_constitutions          # twenty invented constitutions: id, description, text
constitution_rights        # seven rights to code, plus a placebo no constitution contains
toy_constitutions_coding   # which constitution grants which right

# A simulated model with common beliefs about constitutions.
beliefs <- c(
  free_expression = 0.9, judicial_independence = 0.85, right_to_vote = 0.85,
  right_to_education = 0.7, free_press = 0.65, environment = 0.5,
  death_penalty_ban = 0.4, space_travel = 0.01
)
model <- model_mock(constitution_rights, beliefs, leak = 0.6, label = "simulated")

# Copies of each constitution with one right deleted at a time.
test <- make_removal_test(toy_constitutions, constitution_rights)

# Questions about the descriptions (expectations) and about the texts (removal test).
questions <- dplyr::bind_rows(
  questions_without_text(toy_constitutions, constitution_rights),
  questions_with_text(test, constitution_rights, "a national constitution")
)

estimate_cost(questions, model)                       # number of calls and tokens
answers <- ask_models(questions, model, "answers.jsonl")

compare_expectations(answers, toy_constitutions_coding, constitution_rights)
test_removals(answers, removal_truth(test))
```

[`vignette("absentia")`](https://lisalechner.github.io/absentia/articles/absentia.md)
runs this example with two simulated models, draws the figures and
explains the results.

## Reading the results

- [`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md)
  shows, for each model, whether it expects categories more often than
  they occur (`bias`), how far its expectations are from the true shares
  (`mean_abs_error`), and whether it ranks common and rare categories
  correctly (`rank_correlation`). Two checks show a general tendency to
  say yes: a placebo category that no document contains
  (`placebo_yes_pct`), and questions asked both as “does it contain” and
  “does it lack” (`wording_agreement_pct`).
- [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md)
  shows how often each model reports a category that is not in the text
  (a **false presence**) and misses one that is (a **false absence**).
  Its key result compares the same category across documents: how many
  percentage points more often the model reports a deleted category
  where it had expected it (`extra_errors_when_expected`, with an odds
  ratio). A model with a large difference is a poor choice for coding
  that category.
- [`plot_expectations()`](https://lisalechner.github.io/absentia/reference/plot_expectations.md)
  and
  [`plot_removals()`](https://lisalechner.github.io/absentia/reference/plot_removals.md)
  show both results as figures.

## Use your own documents, categories and models

[`vignette("own-models")`](https://lisalechner.github.io/absentia/articles/own-models.md)
walks through a full run. In short, you need:

- **Documents:** a table with an id, a short description and the text of
  each document.
- **Categories:** made with
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md):
  a name, the definition the model should apply, and a pattern that
  finds the article on each category by its heading (for the removal
  test). `constitution_rights` is a starting point for constitutions;
  `trade_provisions` holds nine provisions of trade agreements, with
  their true shares in `trade_provision_shares`.
- **Models:** any mix of local models through Ollama
  ([`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md)),
  Claude
  ([`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md)),
  any service with the OpenAI interface, such as OpenAI, Gemini, Mistral
  or OpenRouter
  ([`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md)),
  or your own function
  ([`model_function()`](https://lisalechner.github.io/absentia/reference/models.md)).

The removal test works best for structured texts such as constitutions,
laws and treaties, where categories correspond to articles or chapters.
[`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md)
deletes the matching articles, renumbers the rest and drops sentences
that refer to a deleted article. Read
[`check_removals()`](https://lisalechner.github.io/absentia/reference/check_removals.md)
before running the models: it shows what was deleted, and whether the
category is still named somewhere else. With
`mentions = c("keep", "remove")` you can also test whether a model
reacts to the category’s name appearing elsewhere in the text.

[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
saves every answer with the model’s settings to a file, so an
interrupted run can be resumed and every result can be traced. Use a
local model for confidential documents: nothing then leaves your
computer.

## Citation

``` r

citation("absentia")
```

Lechner, Lisa (2026). I Didn’t Say It, but You Said I Said It: Do
Language Models Disguise Absence? Working paper.

## Contributing

Bug reports and pull requests are welcome. See the [contribution
guide](https://lisalechner.github.io/absentia/CONTRIBUTING.md) and the
[code of
conduct](https://lisalechner.github.io/absentia/CODE_OF_CONDUCT.md).
