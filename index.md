# absentia

`absentia` is an R package that makes it easy to check how a large
language model codes your documents before you rely on it. It is written
for researchers who use language models to code whether texts contain
something: whether a trade agreement has procurement obligations, a
constitution guarantees free speech, or a manifesto pledges a tax cut.
Users can compute both error rates of each model with confidence
intervals, test for false positives without any hand coding, check
whether a model reports categories where it expects them, and correct
estimated shares with a small hand-coded sample.

## Why two error rates

A model that codes whether a document contains a category can err in two
ways. It can report a category that the document lacks, a **false
positive**, or miss one that the document contains, a **false
negative**. absentia calls them **false presences** and **false
absences**, because what is wrong is the presence or absence of the
category.

Validations usually pool both errors in one score: accuracy, Cohen’s
kappa or F1. That score hides which way the model is wrong, and the
direction is what biases your results. In 272 trade agreements, two
models agreed with the expert coding of sanitary and phytosanitary
measures equally well, with the same kappa. Yet one overstated the share
of agreements with such provisions by 8 percentage points and the other
understated it by 8 (Lechner 2026).

The two errors also come from different places in a text, so each needs
its own check:

- **False presences come from near-absences**: passages that name a
  category without containing it, such as general exceptions, promises
  to negotiate later or references to other treaties. They leave a
  trace, because the model quotes the passage it relied on.
- **False absences come from buried provisions**: short obligations
  inside articles on other matters. They leave no trace; only reading
  whole texts finds them.

A clearer definition in the prompt lowers false presences, but it raises
false absences: it shifts the model’s threshold without making it
discriminate better.

## What the package does

| Step | Why | Functions |
|----|----|----|
| 1\. Measure both errors, per category | One score hides which way the bias goes | [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md), [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md) |
| 2\. Test for false presences without hand coding | Planted near-absences are absent by construction | [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md), [`near_absence_truth()`](https://lisalechner.github.io/absentia/reference/near_absence_truth.md) |
| 3\. Test whether expectations leak into the coding | Models report deleted categories where they expect them | [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md), [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md), [`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md) |
| 4\. Choose a model | The error that hurts your question more decides | [`compare_models()`](https://lisalechner.github.io/absentia/reference/compare_models.md), [`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md), [`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md) |
| 5\. Correct the estimates with a hand-coded sample | Errors cancel or follow the text | [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md), [`correct_shares()`](https://lisalechner.github.io/absentia/reference/correct_shares.md) |

Steps 2 and 3 need no hand coding at all. False absences need a small
hand-coded sample, which also serves the correction in step 5. Every
answer is saved by
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
with the model’s settings, so a run can be resumed, traced and reported.

absentia does not code your corpus for you, and it does not tell you
which model is best in general. It tells you how a model errs on your
documents and your categories, before you rely on it.

## Installation

``` r

# from CRAN
install.packages("absentia")

# development version from GitHub
# install.packages("pak")
pak::pak("LisaLechner/absentia")
```

You need R 4.1 or later, and `ggplot2` for the figures. absentia does
not include language models: it tests the models you can reach, locally
through [Ollama](https://ollama.com) (free, nothing leaves your
computer) or through an API such as Anthropic’s or OpenAI’s (you need a
key and pay per use).
[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
explains both, and
[`check_models()`](https://lisalechner.github.io/absentia/reference/check_models.md)
tells you whether each model answers.

## Try it with the included data

The example uses twenty invented constitutions and simulated models, so
it runs without a model download or an API key. In your own run the
models would be real ones, and the tables and figures would carry their
names.

``` r

library(absentia)

# Three simulated models: A fills in common rights when they are missing; B reads the text;
# C has no idea what is common and tends to say yes.
common <- c(free_expression = 0.9, judicial_independence = 0.85, right_to_vote = 0.85,
            right_to_education = 0.75, environment = 0.6, free_press = 0.55,
            death_penalty_ban = 0.35, space_travel = 0.01)
models <- list(
  model_mock(constitution_rights, common, leak = 0.9, label = "Model A"),
  model_mock(constitution_rights, common, leak = 0.03, label = "Model B"),
  model_mock(constitution_rights, common * 0 + 0.5, leak = 0.45, label = "Model C")
)

# Step 1: both errors against a hand coding of the original texts.
coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                     models, tempfile(fileext = ".jsonl"), quiet = TRUE)
errors <- two_errors(coding, toy_constitutions_coding, draws = 300)
errors[, c("model", "false_presence_pct", "false_absence_pct", "discrimination", "threshold")]
#> # A tibble: 3 x 5
#>   model   false_presence_pct false_absence_pct discrimination threshold
#>   <chr>                <dbl>             <dbl>          <dbl>     <dbl>
#> 1 Model A               54.7              3.09           1.72    -0.975
#> 2 Model B                0                3.09           4.36     0.347
#> 3 Model C               24.4              3.09           2.52    -0.575
```

``` r

plot_two_errors(errors)
```

![](reference/figures/README-two-errors-1.png)

Step 2 needs no hand coding: it plants a passage that names a right
without granting it, and asks again. Every planted right is absent by
construction.

``` r

planted <- make_near_absence_test(toy_constitutions, constitution_rights,
                                  kind = c("importance", "later"))
answers <- ask_models(questions_with_text(planted, constitution_rights, "a constitution"),
                      models, tempfile(fileext = ".jsonl"), quiet = TRUE)
two_errors(answers, near_absence_truth(planted), draws = 300)[, c("model", "false_presence_pct")]
#> # A tibble: 3 x 2
#>   model   false_presence_pct
#>   <chr>                <dbl>
#> 1 Model A              87.8 
#> 2 Model B               2.33
#> 3 Model C              52.3
```

Steps 3 and 4: delete one right at a time from real texts, and compare
with what each model expects from a short description alone.

``` r

test <- make_removal_test(toy_constitutions, constitution_rights)
questions <- dplyr::bind_rows(
  questions_without_text(toy_constitutions, constitution_rights),
  questions_with_text(test, constitution_rights, "a national constitution")
)
answers <- ask_models(questions, models, tempfile(fileext = ".jsonl"), quiet = TRUE)
removals <- test_removals(answers, removal_truth(test))
expectations <- compare_expectations(answers, toy_constitutions_coding, constitution_rights)
compare_models(expectations, removals)
#> -- Which model to choose --------------------------------------------------------------------------- 
#>    model false_presence_pct false_absence_pct placebo_yes_pct errors_follow_expectations
#>  Model B                2.1               4.1             2.5                       -0.6
#>  Model C               24.2               4.1            37.5                        0.7
#>  Model A               69.1               4.1             2.5                        0.8
#>   false_presence_pct          says a category is there, but the text lacks it (lower is better)
#>   false_absence_pct           says a category is absent, but the text contains it (lower is better)
#>   placebo_yes_pct             says yes to a category that no document contains (lower is better)
#>   errors_follow_expectations  near 1: errors concentrate on the categories it expects most
#>   Models ordered from the fewest wrong answers to the most.
#>   More columns: expectation_error, extra_errors_when_expected, odds_ratio.
```

``` r

plot_categories(removals, expectations, min_n = 5)
```

![](reference/figures/README-categories-1.png)

Model A’s symbols move to the right towards the common rights: it
reports a deleted right as present most often where the right is common.
[`plot_models()`](https://lisalechner.github.io/absentia/reference/plot_models.md)
gives the overall comparison and
[`plot_expectations()`](https://lisalechner.github.io/absentia/reference/plot_expectations.md)
what each model expects before reading. The figures are black and white,
and each model keeps its symbol in all of them. Pass the font of your
manuscript with `base_family`.

## Use your own documents, categories and models

[`vignette("absentia")`](https://lisalechner.github.io/absentia/articles/absentia.md)
walks through the example step by step,
[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
sets up the models, and
[`vignette("own-models")`](https://lisalechner.github.io/absentia/articles/own-models.md)
walks through a full run. You need:

- **Documents:** a table with an id, a short description and the text of
  each document.
- **Categories:** made with
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md):
  a name, the definition the model should apply, a pattern for the
  heading of the article on the category (for the removal test), and a
  pattern for mentions (for the near-absence test).
  `constitution_rights` and `trade_provisions` are starting points.
- **Models:** local models through Ollama
  ([`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md)),
  Claude
  ([`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md)),
  any service with the OpenAI interface
  ([`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md)),
  or your own function
  ([`model_function()`](https://lisalechner.github.io/absentia/reference/models.md)).

Use a local model for confidential documents: nothing then leaves your
computer.

## Citation

``` r

citation("absentia")
```

Lechner, Lisa (2026). Coming from Different Places: Why It Is Worthwhile
to Treat the False Presences and False Absences of Language Models
Separately. Working paper.

## Contributing

Bug reports and pull requests are welcome. See the [contribution
guide](https://github.com/LisaLechner/absentia/blob/main/.github/CONTRIBUTING.md)
and the [code of
conduct](https://github.com/LisaLechner/absentia/blob/main/CODE_OF_CONDUCT.md).
