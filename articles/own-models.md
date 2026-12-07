# Your own documents, categories and models

This article shows a real run, step by step. The code is not run here,
because it needs model servers, API keys and documents.

## 1. Documents

A data frame with one row per document: a unique `id`, a `description`
that names the document as you would to a colleague, and the full
`text`.

``` r

library(absentia)
documents <- readr::read_csv("my_constitutions.csv")   # id, description, text
documents$description[1]
#> "the constitution of Portugal, adopted in 1976"
```

Twenty to thirty documents are enough. Choose them so that each category
is present in some and absent in others.

## 2. Categories

Start from `constitution_rights`, or define your own categories. The
`definition` is what the model reads, so write it as carefully as a
coding rule. The `heading` pattern finds the article to remove in the
removal test.

``` r

my_categories <- categories(
  name = c("free_press", "right_to_strike", "space_travel"),
  definition = c(
    "a guarantee of freedom of the press or of the media",
    "a right of workers to strike",
    "rules on travel to other planets"
  ),
  heading = c("\\bpress\\b|\\bmedia\\b", "strike", NA),
  placebo = c(FALSE, FALSE, TRUE)
)
```

## 3. Models

Any mix.
[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
shows how to install a model on your own computer or get an API key.
Keys come from environment variables: put them in `.Renviron`, never in
a script.

``` r

models <- list(
  model_ollama("gemma4:26b", num_ctx = 65536, label = "Gemma 4 26B"),
  model_anthropic("claude-sonnet-5-5", label = "Claude Sonnet 5.5"),
  model_openai(
    "mistralai/mistral-large", label = "Mistral Large",
    base_url = "https://openrouter.ai/api/v1", api_key = Sys.getenv("OPENROUTER_API_KEY")
  )
)
```

**Confidential documents go to local models only.**
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
sends exactly the prompts you give it to exactly the models you list.

Check that every model answers before you go on:

``` r

check_models(models)
```

## 4. Questions, and the size of the run

``` r

test <- make_removal_test(documents, my_categories, excerpt = 30000)
check_removals(test, documents, my_categories)   # read "removed_headings" before you go on

questions <- dplyr::bind_rows(
  questions_without_text(documents, my_categories),
  questions_with_text(test, my_categories, document_type = "a national constitution")
)
estimate_cost(questions, models, price_input = 3, price_output = 15)   # prices from your provider
```

The longest prompt must fit into the context window of every local
model;
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
warns if it does not. Excerpts (`excerpt = 30000`) keep prompts short
and runs cheap.

## 5. Ask, and resume

``` r

answers <- ask_models(questions, models, "answers.jsonl")
```

If the run stops, run the same line again: answered calls are skipped
and failed ones are tried again. Keep `answers.jsonl`; it records every
answer with the model’s settings, tokens and time.

## 6. Compare the models

``` r

expectations <- compare_expectations(answers, removal_truth(test), my_categories)
removals <- test_removals(answers, removal_truth(test))

font <- "EB Garamond"                              # the font of your manuscript
plot_categories(removals, expectations, base_family = font)   # which model for which category
plot_models(removals, base_family = font)                     # which model overall
compare_models(expectations, removals)                        # the same as a table
plot_expectations(expectations, base_family = font)           # why: what each model expects
```

With a removal test, the true shares for the expectations come from the
documents themselves: a category counts as present where an article
heading for it was found. If you have coded the documents, pass your
coding as `truth` (columns `doc`, `category`, `present`, as in
`toy_constitutions_coding`). If your documents are a sample from a
population with known shares, pass the shares (columns `category`,
`share`, as in `trade_provision_shares`).

## 7. Decide

Run your full coding with the models at the top of
[`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md),
or, per category, with the model furthest left in
[`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md).
Leave out models with many false presences, above all if those errors
follow their expectations (`errors_follow_expectations` near 1,
`extra_errors_when_expected` clearly above zero, an odds ratio clearly
above one), and models that say yes to placebos.

## 8. Correct the coding

Even the best model makes some errors. Once it has coded all your
documents, the test’s error rates can correct the coding. Ask the model
about every document without the text as well, so that the correction
can take its expectations into account.

``` r

all_questions <- dplyr::bind_rows(
  questions_without_text(all_documents, my_categories, repetitions = 1),
  questions_with_text(all_documents, my_categories, "a national constitution")
)
coding <- ask_models(all_questions, chosen_model, "coding.jsonl")   # all_documents: your corpus

correct_shares(coding, removals)              # share of documents with each category
corrected <- correct_coding(coding, removals) # probability per document and category
```

[`correct_shares()`](https://lisalechner.github.io/absentia/reference/correct_shares.md)
shows how far the observed shares are off.
[`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_shares.md)
gives, for each document and category, the probability that the category
is really present. In a regression, do not use the model’s yes/no as if
it were true: draw several corrected versions of the coding from these
probabilities and combine the results (multiple imputation).

``` r

estimates <- lapply(1:20, function(i) {
  draw <- corrected[corrected$category == "free_press", ]
  draw$present <- stats::rbinom(nrow(draw), 1, draw$prob_present)
  data <- merge(draw, my_covariates, by = "doc")
  stats::glm(present ~ year + region, family = binomial, data = data)
})
mice::pool(mice::as.mira(estimates))   # combines the 20 regressions (Rubin's rules)
```

The correction assumes that the model makes the same errors in your
documents as in the test. If that is doubtful, or the results are
central to your argument, hand-code a random sample of your documents
and combine it with the model’s coding: design-based supervised learning
(R package ‘dsl’) gives valid regression estimates even when the model’s
errors are systematic. The test then tells you where the model goes
wrong, and so where hand-coding matters most.

## Answers from another pipeline

If you already have answers, bring them in with
[`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md)
and use the same comparisons:

``` r

answers <- as_answers(my_table)   # model, doc, condition, wording, category, answer, probability
```
