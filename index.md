# absentia

**Check how a language model codes your documents, and correct what it
gets wrong, before you report a share, a trend or a difference between
groups.**

absentia is for researchers who let a language model decide whether
documents contain something: a procurement obligation in a trade
agreement, a right in a constitution, a tax pledge in a manifesto. It
gives you three things that one agreement score cannot:

- **Which way each model errs.** Whether it reports what a text lacks (a
  *false presence*) or misses what a text contains (a *false absence*),
  with intervals, and whether one model errs clearly less than another.
- **A screen that costs no hand coding.** Planted passages that name a
  category without containing it show within minutes which models fall
  for them, before you code a single document.
- **Shares and group differences you can defend.** One random sample of
  about 100 hand-coded documents corrects the model’s shares, within the
  groups you compare, with confidence intervals that hold even when the
  model is biased.

## Why one score is not enough

In 272 trade agreements, two models agreed equally well with the expert
coding of food-safety provisions (same accuracy, same kappa). One
overstated how many agreements contain them by 8 percentage points, the
other understated it by 8. Worse, errors that differ between groups
create differences that are not in the texts: with one model, the share
of agreements with procurement obligations rose by 27 points after 1995;
in the expert coding it did not rise (Lechner 2026). A correction made
within each period with 50 hand-coded agreements removes this trend.

The two errors come from different places in a text, so each needs its
own check. False presences come from **near-absences**, passages that
name a category without containing it (a promise to negotiate later, a
general exception). False absences come from **buried provisions**,
short obligations inside articles on other matters.

## The workflow

![Set up, then step 1 screen (no hand coding), step 2 measure both
errors (a random sample of about 100 documents), step 3 correct shares
and group differences (the same sample); an optional extra tests whether
expectations leak.](reference/figures/workflow.svg)

|  | Question it answers | Hand coding | Functions |
|----|----|----|----|
| **Step 1 · Screen** | Which models report a category where a text only names it? | none | [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md), [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md) |
| **Step 2 · Measure** | How often does each model err, in which direction, and is one clearly better? | a random sample, about 100 documents | [`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md), [`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md), [`plot_two_errors()`](https://lisalechner.github.io/absentia/reference/plot_two_errors.md) |
| **Step 3 · Correct** | What is the share in my corpus, and the difference between my groups? | the same sample | [`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md), [`plot_correction()`](https://lisalechner.github.io/absentia/reference/plot_correction.md) |
| *Extra · Optional* | Do a model’s expectations leak into its reading? | none | [`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md), [`test_removals()`](https://lisalechner.github.io/absentia/reference/test_removals.md) |

The code below runs as it stands: it uses twenty invented constitutions
and three simulated models, so it needs no model download and no API
key. Model A fills in rights that a constitution usually has; Model B
reads carefully; Model C tends to say yes.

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

With real models, replace
[`model_mock()`](https://lisalechner.github.io/absentia/reference/model_mock.md)
by
[`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md),
[`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md)
or
[`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md);
nothing else changes.

## Step 1 · Screen: who is fooled by a mention?

*You need:* your documents and categories. *No hand coding.*

absentia plants a passage that names each category without granting it
(“Rules on the right to vote shall be adopted at a later stage”). Every
planted category is absent by construction, so every “yes” is a false
presence.

``` r

planted <- make_near_absence_test(toy_constitutions, constitution_rights, kind = c("importance", "later"))
answers <- ask_models(questions_with_text(planted, constitution_rights, "a constitution"),
                      models, tempfile(fileext = ".jsonl"), quiet = TRUE)
two_errors(answers, near_absence_truth(planted), draws = 300)[, c("model", "false_presence_pct",
                                                                    "false_presence_pct_low", "false_presence_pct_high")]
#> # A tibble: 3 x 4
#>   model   false_presence_pct false_presence_pct_low false_presence_pct_high
#>   <chr>                <dbl>                  <dbl>                   <dbl>
#> 1 Model A             90.1                     77.7                   96.0 
#> 2 Model B              0.581                    0                      9.23
#> 3 Model C             49.4                     35.1                   63.8
```

*Read it as:* Model A takes most planted mentions for the real thing;
drop it, or expect a large correction in step 3. The screen shows one
error only, and a model may fail it more or less often than it errs in
real texts. Step 2 says how often it errs in yours.

## Step 2 · Measure both errors on a random sample

*You need:* a simple random sample of your documents, coded by hand
(about 100 is a good start).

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

To say that one model errs less than another, compare them on the same
documents. The interval of a difference is much narrower than two
separate intervals suggest:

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

*You need:* the same hand-coded sample, and the model’s coding of all
your documents.

The correction does not trust the model: it uses the sample to learn how
often the model is right when it says “present” and when it says
“absent”, and reweights. Here it rescues even the biased Model A: its
shares were up to 25 points too high, and with only ten hand-coded
documents every true share lies within the corrected interval (we know
the true shares only because the data are invented).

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

Ten hand-coded documents give wide intervals; the table under *How
inference works* shows what 100 give. To compare periods, regions or
types of document, pass `by`: each group is corrected on its own, and a
further row gives the difference between two groups with its interval
(`plot_correction(x, show = "difference")`).

``` r

correct_with_sample(coding, hand, by = data.frame(doc = ids, group = period))
```

## Extra · Do expectations leak into the reading?

Optional, and again without hand coding: delete the article on one
category from each document and see whether a model still reports it,
more often where it expects the category.
[`vignette("absentia")`](https://lisalechner.github.io/absentia/articles/absentia.md)
walks through it.

## How inference works

**What is estimated.** The share of documents in *your* corpus that
contain each category, and the difference between two groups of
documents. Uncertainty comes from the hand-coded sample only; the
model’s coding of all documents is treated as fixed.

**The two errors**
([`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md))
are shares of the hand-coded absent and present cases, with intervals
from bootstrap draws of whole documents, never narrower than a Wilson
interval. Discrimination and threshold (signal detection theory)
separate how well a model tells present from absent from which way it
leans.
[`compare_errors()`](https://lisalechner.github.io/absentia/reference/compare_errors.md)
draws the same documents for both models, so their shared difficulty
cancels.

**The correction**
([`correct_with_sample()`](https://lisalechner.github.io/absentia/reference/correct_with_sample.md))
by default post-stratifies on the model’s answer (Tenenbein 1970): among
the sampled documents the model calls present, the share that really is,
and the same for those it calls absent, weighted by how many documents
of the corpus the model puts in each. `split = "none"` gives the
difference estimator instead. Both are unbiased whatever errors the
model makes, as long as the sample is a simple random sample (stratified
by group or by the model’s answer is fine too). Intervals use the t
distribution and the finite-population correction, and they never shrink
to zero width when the sample happens to contain no disagreement.

**Checked by simulation** (`data-raw/coverage.R`, 96 settings, 2,000
runs each): the default intervals contain the true share in at least
95.7 per cent of runs in every setting. With 100 hand-coded documents in
a corpus of 272, the 95 per cent interval is on average ±8 points,
against ±11 for the hand-coded sample alone; for categories in 30 to 70
per cent of documents, ±9 to 10 against ±14, about what twice as many
hand-coded documents would give on their own. For rare categories the
model adds nothing, and the hand-coded sample alone is as precise.

**Not covered.** Which *individual* documents contain a category remains
the model’s guess. For regressions on the coded documents, use
design-based supervised learning (Egami et al. 2023; R package ‘dsl’)
with the same sample.

## What to report

1.  The models, their versions and settings (saved by
    [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
    with every answer).
2.  How the hand-coded sample was drawn and its size.
3.  Both error rates of each model with intervals, not one agreement
    score.
4.  Corrected shares and differences with their intervals, and which
    estimator (`method`).

## Installation

``` r

install.packages("absentia")                 # from CRAN
pak::pak("LisaLechner/absentia")             # development version
```

absentia does not include language models. It tests those you can reach:
locally through [Ollama](https://ollama.com) (free; nothing leaves your
computer, so use it for confidential documents) or through an API such
as Anthropic’s or OpenAI’s (a key, pay per use).
[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
explains both, and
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
