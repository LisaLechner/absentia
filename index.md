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

| Step | What you learn | Hand coding | Functions |
|----|----|----|----|
| 1\. Screen models with planted near-absences | Which models report a category where a text only names it | None | [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md), [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md) |
| 2\. Measure both errors on a hand-coded random sample | False presences and false absences, and whether one model is clearly better than another | A random sample, about 100 documents | [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md), [`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md), [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md) |
| 3\. (Optional) Test whether expectations leak into the coding | Whether a model reports a deleted category where it expects one | None | [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md), [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md), [`compare_models()`](https://lisalechner.github.io/absentia/reference/compare_models.md), [`plot_categories()`](https://lisalechner.github.io/absentia/reference/plot_categories.md) |
| 4\. Code all documents and correct the shares, within the groups you compare | Shares with honest intervals, free of the model’s bias | The same sample | [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md), [`correct_coding()`](https://lisalechner.github.io/absentia/reference/correct_coding.md) |

Step 1 costs a few dozen prompts per model and no hand coding: use it to
drop models that fall for near-absences before you spend time on a
hand-coded sample. It shows only one of the two errors, and a model can
fail it more often than it errs in real texts; the hand-coded sample in
step 2 says how often the chosen model errs in your documents. Every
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

# Step 1, no hand coding: plant a passage that names a right without granting it, and ask.
# Every planted right is absent by construction, so every "yes" is a false presence.
planted <- make_near_absence_test(toy_constitutions, constitution_rights,
                                  kind = c("importance", "later"))
answers <- ask_models(questions_with_text(planted, constitution_rights, "a constitution"),
                      models, tempfile(fileext = ".jsonl"), quiet = TRUE)
two_errors(answers, near_absence_truth(planted), draws = 300)[, c("model", "false_presence_pct")]
#> # A tibble: 3 x 2
#>   model   false_presence_pct
#>   <chr>                <dbl>
#> 1 Model A             90.1  
#> 2 Model B              0.581
#> 3 Model C             49.4
```

Step 2: both errors against a hand coding (here of all twenty texts; in
your own work, a random sample), and the differences between the models
on the same documents.

``` r

coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                     models, tempfile(fileext = ".jsonl"), quiet = TRUE)
errors <- two_errors(coding, toy_constitutions_coding, draws = 300)
errors[, c("model", "false_presence_pct", "false_absence_pct", "discrimination", "threshold")]
#> # A tibble: 3 x 5
#>   model   false_presence_pct false_absence_pct discrimination threshold
#>   <chr>                <dbl>             <dbl>          <dbl>     <dbl>
#> 1 Model A              57.0               2.06           1.82   -1.08  
#> 2 Model B               2.33              2.06           3.89   -0.0471
#> 3 Model C              29.1               2.06           2.54   -0.725
compare_errors(coding, toy_constitutions_coding, against = "Model B", draws = 300) |>
  subset(measure == "false_presence_pct")
#> # A tibble: 2 x 8
#>   model_a model_b n_docs measure            difference difference_low difference_high excludes_zero
#>   <chr>   <chr>    <int> <chr>                   <dbl>          <dbl>           <dbl> <lgl>        
#> 1 Model A Model B     20 false_presence_pct       54.7           43.4            64.6 TRUE         
#> 2 Model C Model B     20 false_presence_pct       26.7           17.6            37.6 TRUE
```

``` r

plot_two_errors(errors)
```

![](reference/figures/README-two-errors-1.png)

Model A reports many absent rights as present; Model B rarely errs
either way. The bar shows how far a model leans to one side.

Step 4: code all documents with the chosen model, hand-code a random
sample, and correct the shares, within the groups you want to compare
(here, two invented periods).

``` r

set.seed(1)
hand <- subset(toy_constitutions_coding, doc %in% sample(toy_constitutions$id, 10))
periods <- data.frame(doc = toy_constitutions$id, group = rep(c("before 1990", "after 1990"), each = 10))
chosen <- subset(coding, model == "Model B")
correct_with_sample(chosen, hand, by = periods)[, c("category", "group", "model_pct",
                                                     "corrected_pct", "corrected_low", "corrected_high")]
#> No sampled document for 2 model-category-group combinations: left out.
#> # A tibble: 21 x 6
#>    category          group                      model_pct corrected_pct corrected_low corrected_high
#>    <chr>             <chr>                          <dbl>         <dbl>         <dbl>          <dbl>
#>  1 death_penalty_ban before 1990                       20            20           0             48.7
#>  2 death_penalty_ban after 1990                        50            50          21.3           78.7
#>  3 death_penalty_ban after 1990 minus before 1~        30            30         -10.6           70.6
#>  4 environment       before 1990                       70            70          41.3           98.7
#>  5 environment       after 1990                        55            45          12.3           77.7
#>  6 environment       after 1990 minus before 1~       -15           -25         -68.5           18.5
#>  7 free_expression   before 1990                       80            90          57.3          100  
#>  8 free_expression   after 1990                        80            90          57.3          100  
#>  9 free_expression   after 1990 minus before 1~         0             0         -46.3           46.3
#> 10 free_press        before 1990                       55            55          26.3           83.7
#> # i 11 more rows
```

With ten hand-coded documents the intervals are wide;
[`vignette("own-models")`](https://lisalechner.github.io/absentia/articles/own-models.md)
shows how many documents a given precision needs. Step 3, the removal
test, is shown in
[`vignette("absentia")`](https://lisalechner.github.io/absentia/articles/absentia.md).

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
