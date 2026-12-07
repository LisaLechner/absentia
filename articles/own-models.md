# Your own models and documents

This article shows a real run. The code is not evaluated here, because
it needs model servers, API keys and documents.

## 1. Documents

A data frame with one row per document: a unique `id`, a `description`
that names the document as you would to a colleague, and the full
`text`.

``` r

library(absentia)
docs <- readr::read_csv("my_agreements.csv")   # id, description, text
docs$description[1]
#> "the free trade agreement between Chile and Korea, signed in 2003"
```

Twenty documents are enough for a first look; choose them so that each
provision is present in some and absent in others.

## 2. Provisions

Use `desta_core` for trade agreements, or define your own. The `label`
is what the model reads; write it as precisely as your coding rules. The
`pattern` finds the article to remove.

``` r

my_provisions <- provisions(
  name    = c("royalties", "capital_gains", "space_mining"),
  label   = c("rules on the taxation of royalties",
              "rules on the taxation of capital gains",
              "rules on the taxation of mining on the Moon"),
  pattern = c("royalt", "capital gains", NA),
  placebo = c(FALSE, FALSE, TRUE)
)
```

## 3. Models

Any mix. Keys come from environment variables (put them in
`~/.Renviron`, never in a script).

``` r

models <- list(
  model_ollama("gemma4:26b", num_ctx = 65536, label = "Gemma 4 26B"),
  model_anthropic("claude-sonnet-5-5", label = "Claude Sonnet 5.5"),
  model_openai("mistralai/mistral-large", label = "Mistral Large",
               base_url = "https://openrouter.ai/api/v1", api_key = Sys.getenv("OPENROUTER_API_KEY"))
)
```

**Confidential documents** must only go to local models.
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
sends exactly the prompts you give it to exactly the models you list.

## 4. Questions, and their size

``` r

ab <- ablate_docs(docs, my_provisions, excerpt = 30000)
ablation_report(ab, docs)            # read the "removed" column before going on

items <- dplyr::bind_rows(
  expectation_items(docs, my_provisions),
  reading_items(ab, my_provisions, doc_type = "a bilateral tax treaty")
)
estimate_load(items, models, price_in = 3, price_out = 15)
```

The longest prompt must fit into the context window of every local
model;
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
warns if it does not.

## 5. Ask, and resume

``` r

ans <- ask_models(items, models, "answers.jsonl")
```

If the run stops (a closed laptop, a network error), run the same line
again: answered calls are skipped and failed ones retried. Keep
`answers.jsonl`; it records every answer with the model’s settings,
tokens and time.

## 6. Measure and show

``` r

prof <- presumption_profile(ans, ablation_truth(ab), my_provisions)
dt <- disguise_test(ans, ablation_truth(ab))
prof
dt

plot_presumptions(prof, base_family = "EB Garamond")
plot_disguise(dt, base_family = "EB Garamond")
```

With a deletion test, the true shares for step 0 come from the documents
themselves (a provision counts as present where an article for it was
found). With coded documents, pass your coding as `truth`; with a known
population, pass shares as in `desta_core_shares`.

## Answers from another pipeline

If you already have answers, bring them in with
[`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md)
and use the same measures:

``` r

ans <- as_answers(my_table)   # model, doc, condition, wording, provision, answer, probability
```
