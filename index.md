# absentia

Language models increasingly code legal and political texts: whether a
trade agreement contains procurement obligations, whether a constitution
guarantees a free press, whether a manifesto pledges a tax cut. Whether
a model is good enough for such a task is usually judged by one score
against a hand coding, such as accuracy, Cohen’s kappa or F1. This
score, however, pools two errors. A model can report a category that a
text lacks, a **false presence**, or miss one that a text contains, a
**false absence**. absentia measures the two errors separately and
corrects the shares that a model produces.

The package offers three things that one agreement score cannot:

- **The direction of each model’s errors**, with intervals, and a test
  of whether one model errs clearly less than another.
- **A screen without hand coding.** absentia inserts passages that name
  a category without containing it. In a few hours on a laptop, this
  shows which models fall for them.
- **Shares and group differences that hold.** One random sample of 50 to
  100 hand-coded documents corrects the shares within the groups you
  compare, even if the model is biased.

## Why one score falls short

An example from 272 trade agreements shows what is at stake. Two models
agree with the expert coding of food-safety provisions to the same
degree: their accuracy and their kappa are nearly the same. Yet one
overstates how many agreements contain such provisions by 8 percentage
points, and the other understates it by 8. It gets worse when errors
differ between the groups a researcher compares. With one model, the
share of these agreements with procurement obligations rose by 27
percentage points after 1995. According to the expert coding, it hardly
changed: what spread were promises to negotiate on procurement later. A
correction within each period, based on 50 hand-coded agreements,
removes this trend. Across five models and nine provisions, it brings
each model’s trend from as much as 33 points away from the expert coding
to within 2 points on average (Lechner 2026).

The two errors come from different passages of a text. False presences
come from **near-absences**: passages that name a category without
containing it, such as a promise to negotiate later or a general
exception. False absences come from **buried obligations**: short
obligations within articles on other matters. Hence, each error needs
its own check.

## The workflow

![Set up, then step 1 screen (no hand coding), step 2 measure both
errors (a random sample of 50 to 100 documents), step 3 correct shares
and group differences (the same sample); an optional extra tests whether
expectations leak.](reference/figures/workflow.svg)

|  | Question it answers | Hand coding | Functions |
|----|----|----|----|
| **Step 1 · Screen** | Which models report a category where a text only names it? | none | [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md), [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md) |
| **Step 2 · Measure** | How often does each model err, in which direction, and is one clearly better? | a random sample, 50 to 100 documents | [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md), [`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md), [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md) |
| **Step 3 · Correct** | What is the share in my corpus, and the difference between my groups? | the same sample | [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md), [`plot_correction()`](https://lisalechner.github.io/absentia/reference/plot_correction.md) |
| Extra · optional | Do a model’s expectations leak into its reading? | none | [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md), [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md) |

The code below runs as it is. It uses twenty invented constitutions and
three simulated models, so it needs neither a model download nor an API
key. Model A fills in the rights that a constitution usually grants.
Model B reads carefully. Model C tends to say yes.

``` r

library(absentia)
common <- c(free_expression = 0.9, judicial_independence = 0.85, right_to_vote = 0.85,
            right_to_education = 0.75, environment = 0.6, free_press = 0.55,
            death_penalty_ban = 0.35, space_travel = 0.01)
models <- list(
  model_mock(constitution_rights, common, leak = 0.9, label = "Model A"),
  model_mock(constitution_rights, common, leak = 0.03, label = "Model B"),
  model_mock(constitution_rights, common * 0 + 0.5, leak = 0.45, label = "Model C")
)
```

For real models, replace
[`model_mock()`](https://lisalechner.github.io/absentia/reference/model_mock.md)
by
[`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md),
[`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md)
or
[`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md).
Nothing else changes.

## Step 1 · Screen: who is fooled by a mention?

**What you need:** your documents and categories. No hand coding.

absentia inserts a passage that names each category without granting it
(“Rules on the right to vote shall be adopted at a later stage”). The
inserted category is absent by construction. Every “yes” is therefore a
false presence.

``` r

inserted <- make_near_absence_test(toy_constitutions, constitution_rights, kind = c("importance", "later"))
answers <- ask_models(questions_with_text(inserted, constitution_rights, "a constitution"),
                      models, tempfile(fileext = ".jsonl"), quiet = TRUE)
two_errors(answers, near_absence_truth(inserted), draws = 300)[, c("model", "false_presence_pct",
                                                                    "false_presence_pct_low", "false_presence_pct_high")]
#> # A tibble: 3 x 4
#>   model   false_presence_pct false_presence_pct_low false_presence_pct_high
#>   <chr>                <dbl>                  <dbl>                   <dbl>
#> 1 Model A             90.1                     77.7                   96.0 
#> 2 Model B              0.581                    0                      9.23
#> 3 Model C             49.4                     35.1                   63.8
```

In other words, Model A takes most inserted mentions for the real thing:
drop it, or expect a large correction in step 3. The screen shows only
one of the two errors, and a model may fail it more or less often than
it errs in real texts. Step 2 tells how often it errs in your texts.

## Step 2 · Measure both errors on a random sample

**What you need:** a simple random sample of your documents, coded by
hand. 50 to 100 documents are a good start, and at least 30 in each
group you compare.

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
```

``` r

plot_two_errors(errors)
```

![Dot plot of the two error rates per model: Model A reports many absent
rights as present, Model B rarely errs either
way.](reference/figures/README-two-errors-1.png)

Does one model err less than another? Compare them on the same
documents. The interval of a difference is much narrower than two
separate intervals suggest.

``` r

compare_errors(coding, toy_constitutions_coding, against = "Model B", draws = 300) |>
  subset(measure == "false_presence_pct", c(model_a, model_b, difference, difference_low,
                                            difference_high, excludes_zero))
#> # A tibble: 2 x 6
#>   model_a model_b difference difference_low difference_high excludes_zero
#>   <chr>   <chr>        <dbl>          <dbl>           <dbl> <lgl>        
#> 1 Model A Model B       54.7           43.4            64.6 TRUE         
#> 2 Model C Model B       26.7           17.6            37.6 TRUE
```

## Step 3 · Correct the shares, within the groups you compare

**What you need:** the same hand-coded sample and the model’s coding of
all your documents.

The correction does not trust the model. It uses the sample to learn how
often the model is right when it says “present” and when it says
“absent”, and weights the answers accordingly. Even the biased Model A
then gives shares that hold: its shares were up to 25 percentage points
too high, and with only ten hand-coded documents every true share lies
within the corrected interval. We know the true shares only because the
data are invented.

``` r

set.seed(1)
hand <- subset(toy_constitutions_coding, doc %in% sample(toy_constitutions$id, 10))
corrected <- correct_with_sample(subset(coding, model == "Model A"), hand)
# the invented constitutions are coded in full, so here we also know the true shares
corrected$true_pct <- 100 * c(tapply(toy_constitutions_coding$present,
                                   toy_constitutions_coding$category, mean))[corrected$category]
corrected[, c("category", "model_pct", "corrected_pct", "corrected_low", "corrected_high", "true_pct")]
#> # A tibble: 7 x 6
#>   category              model_pct corrected_pct corrected_low corrected_high true_pct
#>   <chr>                     <dbl>         <dbl>         <dbl>          <dbl>    <dbl>
#> 1 death_penalty_ban          57.5          31.1          8.19           54.0       35
#> 2 environment                85            60           37.9            82.1       60
#> 3 free_expression            90            80           58.1           100         90
#> 4 free_press                 75            56.7         32.8            80.6       55
#> 5 judicial_independence      97.5          90           72.0           100         85
#> 6 right_to_education         92.5          80           58.1           100         75
#> 7 right_to_vote             100           100           84.8           100         85
```

``` r

plot_correction(corrected)
```

![For each right, the share Model A reports (open circle), the corrected
share with its interval (filled circle) and the true share (vertical
bar).](reference/figures/README-correction-1.png)

Ten hand-coded documents give wide intervals: a correction moves the
share toward the truth on average, not in every small sample. The
section on inference shows how narrow 100 documents make the intervals.
To compare periods, regions or types of documents, pass `by`. absentia
then corrects each group on its own and adds the difference between two
groups, with its interval (`plot_correction(x, show = "difference")`).
Code at least 30 documents by hand in each group.

``` r

year   <- as.integer(sub(".*adopted in ", "", toy_constitutions$description))
period <- data.frame(doc = toy_constitutions$id, group = ifelse(year < 1990, "before 1990", "1990 and later"))
correct_with_sample(subset(coding, model == "Model A"), hand, by = period)
```

## Extra · Do expectations leak into the reading?

This test is optional and needs no hand coding either. absentia deletes
the article on one category from each document and asks whether a model
still reports the category, and whether it does so more often where it
expects the category.
[`vignette("absentia")`](https://lisalechner.github.io/absentia/articles/absentia.md)
walks through the test.

## How inference works

**What absentia estimates.** absentia estimates the share of documents
in your corpus that contain a category, and the difference between two
groups of documents. The uncertainty stems from the hand-coded sample
alone; the model’s coding of all documents counts as fixed.

**The two errors.**
[`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
reports false presences as a share of the absent cases in the hand-coded
sample and false absences as a share of the present ones. The intervals
come from bootstrap draws of whole documents and are never narrower than
a Wilson interval. Discrimination and threshold, taken from signal
detection theory, separate two things: how well a model tells present
from absent, and in which direction it leans.
[`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md)
draws the same documents for both models, so that what makes a document
hard cancels out.

**The correction.** By default,
[`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md)
post-stratifies on the model’s answer (Tenenbein 1970). Among the
sampled documents that the model calls present, it takes the share that
really contains the category, and the same for those it calls absent. It
then weights the two by how many documents of the corpus the model puts
in each group. `split = "none"` uses the difference estimator instead.
Both are unbiased, whatever errors the model makes, as long as the
sample is a simple random sample; a sample stratified by group or by the
model’s answer works as well. The intervals use the t distribution and
the finite-population correction. They never shrink to zero, even if the
sample happens to contain no disagreement.

**The simulation check.** `data-raw/coverage.R` tests the intervals in
96 settings with 2,000 runs each. In every setting, the default interval
contains the true share in at least 95.7 per cent of the runs. With 100
hand-coded documents in a corpus of 272, the 95 per cent interval is on
average 8 percentage points wide (±4), against 11 (±5.5) for the
hand-coded sample alone. For categories in 30 to 70 per cent of the
documents, it is 7 to 12 points wide, depending on how often the model
errs, against 14. This is about what 150 hand-coded documents would
achieve on their own. For rare categories, the model adds nothing, and
the hand-coded sample alone is as precise.

**What absentia does not do.** Which single document contains a category
remains the model’s guess. For regressions on the coded documents, use
design-based supervised learning (Egami et al. 2023; R package ‘dsl’)
with the same sample.

## What to report

1.  The models, their versions and settings.
    [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
    saves them with every answer.
2.  How you drew the hand-coded sample, and its size.
3.  Both error rates of each model, with intervals, instead of one
    agreement score.
4.  The corrected shares and differences, with their intervals, and the
    estimator (`method`).

## Installation

``` r

install.packages("absentia")                 # from CRAN
pak::pak("LisaLechner/absentia")             # development version
```

absentia does not include language models. It tests the models you can
reach: locally through [Ollama](https://ollama.com), which is free and
keeps every text on your computer, or through an API such as Anthropic’s
or OpenAI’s, which needs a key and costs per use. For confidential
documents, use a local model.
[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
explains both ways, and
[`check_models()`](https://lisalechner.github.io/absentia/reference/check_models.md)
tells you whether each model answers.
[`vignette("own-models")`](https://lisalechner.github.io/absentia/articles/own-models.md)
walks through a full run on your own documents.

## Citation

Lechner, Lisa (2026). Coming from Different Places: Two Errors in Coding
Legal Texts with Language Models. Working paper. See
`citation("absentia")`.

Bug reports and pull requests are welcome: see the [contribution
guide](https://github.com/LisaLechner/absentia/blob/main/.github/CONTRIBUTING.md)
and the [code of
conduct](https://github.com/LisaLechner/absentia/blob/main/CODE_OF_CONDUCT.md).
