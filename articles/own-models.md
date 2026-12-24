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

## 8. Correct the shares

Even the best model makes some errors. Once it has coded all your
documents, draw a random sample of them, code it by hand, and correct
with that sample. The tests told you which model to use; they do not
tell you how often that model errs in your documents, because a planted
passage is not a real text. Decide before you look at the results which
estimate you will report.

``` r

coding <- ask_models(questions_with_text(all_documents, my_categories, "a national constitution"),
                     chosen_model, "coding.jsonl")          # all_documents: your corpus

set.seed(1)
to_code <- sample(all_documents$id, 100)                     # code these by hand
hand <- read.csv("hand_coded_sample.csv")                    # doc, category, present

correct_with_sample(coding, hand)                            # share of documents with each category
correct_with_sample(coding, hand, split = "none")            # the difference estimator instead
correct_with_sample(coding, hand, by = my_groups)            # within groups (doc, group), and their difference
```

Compare groups (decades, regions, types of document) only through
corrections made within each group: a model’s errors can differ between
groups and then create a difference that is not in the texts, or hide
one that is. Draw the sample so that every group has enough hand-coded
documents.

**How many documents to code by hand?** The table gives the average
half-width of the 95 per cent interval (in percentage points) for a
corpus of 3,000 documents and a model that errs in 10 per cent of cases
in each direction (simulated with the package).

| Share of documents with the category | Hand-coded documents | Corrected, `split = "none"` | Corrected, `split = "answer"` | Sample alone |
|----|----|----|----|----|
| 5% | 50 | ±6.8 | ±6.5 | ±6.6 |
| 5% | 100 | ±5.1 | ±4.5 | ±4.6 |
| 5% | 200 | ±3.8 | ±2.9 | ±3.0 |
| 30% | 50 | ±9.0 | ±9.2 | ±12.1 |
| 30% | 100 | ±6.3 | ±6.2 | ±8.6 |
| 30% | 200 | ±4.1 | ±4.0 | ±6.0 |

For common categories the model’s coding makes the estimate much more
precise than the sample alone; for rare categories it helps little, and
a larger sample is the only remedy. Within groups, each group needs its
own sample of this size.

A corrected share is about the whole corpus. For regressions on the
documents, do not use the model’s yes or no as if it were true, and do
not impute from fixed error rates: combine the hand-coded sample with
the model’s coding through design-based supervised learning (R package
‘dsl’), which gives valid estimates and standard errors even when the
model’s errors are systematic.
[`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_coding.md)
gives, for each document and category, the probability that the category
is present, given the model’s answer: useful as weights, or to see which
documents to read first.

## Answers from another pipeline

If you already have answers, bring them in with
[`as_answers()`](https://lisalechner.github.io/absentia/reference/as_answers.md)
and use the same comparisons:

``` r

answers <- as_answers(my_table)   # model, doc, condition, wording, category, answer, probability
```
