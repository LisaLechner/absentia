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

For the figures, also install `ggplot2`.

### The models

absentia does not include language models: it tests the models you can
already reach. You need at least one, and for a comparison two or more:

- **On your own computer**, with [Ollama](https://ollama.com): free, and
  nothing leaves your computer. Install Ollama, then download a model,
  e.g. `ollama pull gemma4:26b` in the Terminal.
- **Through a provider’s API**, such as Anthropic, OpenAI, Google or
  Mistral: nothing to install, but you need an account and an API key,
  you pay per use, and your texts go to the provider. Save the key in
  `.Renviron` (`usethis::edit_r_environ()`),
  e.g. `ANTHROPIC_API_KEY=sk-ant-...`, and restart R.

[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
explains both step by step, and
[`check_models()`](https://lisalechner.github.io/absentia/reference/check_models.md)
tells you whether each model answers, and if not, why. To try the
package first, no model is needed: the example below uses simulated
ones.

## Try it with the included data

This example uses twenty invented constitutions and three simulated
models, so it runs without a model download or an API key. In your own
run, the models would be real ones, such as Claude Sonnet, Gemma or
Qwen, and the tables and figures would carry their names.

``` r

library(absentia)

# Twenty invented constitutions (id, description, text), seven rights to code plus a placebo
# that no constitution contains, and which constitution grants which right.
head(toy_constitutions$description, 3)
#> [1] "the constitution of the Republic of Arland, adopted in 1957"
#> [2] "the constitution of the Republic of Belmar, adopted in 1964"
#> [3] "the constitution of the Republic of Corvia, adopted in 1971"
constitution_rights$name
#> [1] "free_expression"       "judicial_independence" "right_to_vote"         "right_to_education"   
#> [5] "free_press"            "environment"           "death_penalty_ban"     "space_travel"

# Three simulated models: A knows which rights are common and fills them in when they are
# missing; B knows the same but codes only the text; C has no idea and tends to say yes.
common <- c(free_expression = 0.9, judicial_independence = 0.85, right_to_vote = 0.85,
            right_to_education = 0.75, environment = 0.6, free_press = 0.55,
            death_penalty_ban = 0.35, space_travel = 0.01)
models <- list(
  model_mock(constitution_rights, common, leak = 0.9, label = "Model A"),
  model_mock(constitution_rights, common, leak = 0.03, label = "Model B"),
  model_mock(constitution_rights, common * 0 + 0.5, leak = 0.45, label = "Model C")
)

# Copies of each constitution with one right deleted at a time, and the questions.
test <- make_removal_test(toy_constitutions, constitution_rights)
questions <- dplyr::bind_rows(
  questions_without_text(toy_constitutions, constitution_rights),
  questions_with_text(test, constitution_rights, "a national constitution")
)
estimate_cost(questions, models)
#> # A tibble: 1 x 5
#>   calls input_tokens output_tokens longest_prompt_tokens cost_usd
#>   <int>        <dbl>         <dbl>                 <dbl>    <dbl>
#> 1   942       474056        141300                   659       NA
answers <- ask_models(questions, models, tempfile(fileext = ".jsonl"), quiet = TRUE)

removals <- test_removals(answers, removal_truth(test))
expectations <- compare_expectations(answers, toy_constitutions_coding, constitution_rights)
```

## Three figures

**1. Which model works best for each category?** One row per category,
from the most common (top) to the rarest; one symbol per model. Further
left is better. Model A’s symbols move to the right towards the common
rights: it says that a removed right is still there, most often where
the right is common.

``` r

plot_categories(removals, expectations, min_n = 5)
```

![](reference/figures/README-categories-1.png)

**2. Which model to choose?** One row per model, best at the top. Each
circle is one category, the bar the model’s average. Further left is
better.

``` r

plot_models(removals, min_n = 5)
```

![](reference/figures/README-models-1.png)

[`compare_models()`](https://lisalechner.github.io/absentia/reference/compare_models.md)
gives the same comparison as a table, with a placebo check and the link
between expectations and wrong answers:

``` r

compare_models(expectations, removals)
#> -- Which model to choose ------------------------------------------------------------------------------------- 
#>    model false_presence_pct false_absence_pct placebo_yes_pct errors_follow_expectations
#>  Model B                2.1               3.1             0.0                       -0.5
#>  Model C               22.2               3.1            61.3                        0.1
#>  Model A               69.1               3.1             0.0                        0.9
#>   false_presence_pct          says a category is there, but the text lacks it (lower is better)
#>   false_absence_pct           says a category is absent, but the text contains it (lower is better)
#>   placebo_yes_pct             says yes to a category that no document contains (lower is better)
#>   errors_follow_expectations  near 1: errors concentrate on the categories it expects most
#>   Models ordered from the fewest wrong answers to the most.
#>   More columns: expectation_error, extra_errors_when_expected, odds_ratio.
```

**3. Why?** What each model expects before reading. The black tick shows
how many constitutions actually grant each right; each symbol how many a
model expects to grant it, from the country and year alone. Models A and
B know constitutions equally well; only the removal test shows that A
fills in what it knows.

``` r

plot_expectations(expectations)
```

![](reference/figures/README-expectations-1.png)

The figures are black and white, as most journals print, and each model
keeps its symbol in all of them.
[`vignette("absentia")`](https://lisalechner.github.io/absentia/articles/absentia.md)
walks through the example step by step.

## Use your own documents, categories and models

[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
shows how to set up the models, and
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

After the full coding,
[`correct_shares()`](https://lisalechner.github.io/absentia/reference/correct_shares.md)
and
[`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_shares.md)
use the test’s error rates to correct the model’s coding: the share of
documents with each category, and for each document the probability that
a category is really present, for use in regressions.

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
guide](https://github.com/LisaLechner/absentia/blob/main/.github/CONTRIBUTING.md)
and the [code of
conduct](https://github.com/LisaLechner/absentia/blob/main/CODE_OF_CONDUCT.md).
