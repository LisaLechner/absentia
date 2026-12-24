# Get started

Suppose you want to code which constitutions guarantee freedom of the
press, the right to vote or a ban on the death penalty, and you plan to
let a language model do the coding. Before you send hundreds of
constitutions to several models, check how each model errs: whether it
reports rights that a constitution lacks, misses rights that it grants,
and whether what it assumes about constitutions shows up in its answers.
This article walks through these checks.

It starts with the optional removal test (the extra in the README),
because that test shows why models err, and ends with the near-absence
screen and the two errors (steps 1 and 2). It uses twenty invented
constitutions and three simulated models, so it runs without a model
server or an API key. With real models, you replace
[`model_mock()`](https://lisalechner.github.io/absentia/reference/model_mock.md)
by
[`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md),
[`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md)
or
[`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md);
nothing else changes.

## Words used here

- A **category** is what you code: here, a right that a constitution may
  or may not grant.
- An **expectation** is how likely a model thinks a category is in a
  document, judged from a short description of the document without its
  text.
- In a **removal test**, the article on one category is deleted from a
  document, so the category is absent by construction and nobody has to
  code anything by hand.
- A **false presence**: the model says a category is there, but the text
  lacks it. A **false absence**: the model says a category is absent,
  but the text contains it.
- Expectations **leak** when false presences are more frequent where the
  model expected the category.
- A **near-absence** is a passage that names a category without
  containing it, such as a promise to regulate the matter later.

## The documents and the categories

``` r

library(absentia)
toy_constitutions[, c("id", "description")]
#> # A tibble: 20 × 2
#>    id       description                                                  
#>    <chr>    <chr>                                                        
#>  1 arland   the constitution of the Republic of Arland, adopted in 1957  
#>  2 belmar   the constitution of the Republic of Belmar, adopted in 1964  
#>  3 corvia   the constitution of the Republic of Corvia, adopted in 1971  
#>  4 dunmore  the constitution of the Republic of Dunmore, adopted in 1978 
#>  5 estrel   the constitution of the Republic of Estrel, adopted in 1985  
#>  6 falmouth the constitution of the Republic of Falmouth, adopted in 1992
#>  7 gorran   the constitution of the Republic of Gorran, adopted in 1999  
#>  8 hallis   the constitution of the Republic of Hallis, adopted in 2006  
#>  9 ister    the constitution of the Republic of Ister, adopted in 2013   
#> 10 jorvik   the constitution of the Republic of Jorvik, adopted in 1950  
#> 11 kelda    the constitution of the Republic of Kelda, adopted in 1957   
#> 12 lunor    the constitution of the Republic of Lunor, adopted in 1964   
#> 13 marrow   the constitution of the Republic of Marrow, adopted in 1971  
#> 14 norvane  the constitution of the Republic of Norvane, adopted in 1978 
#> 15 ostrel   the constitution of the Republic of Ostrel, adopted in 1985  
#> 16 pellan   the constitution of the Republic of Pellan, adopted in 1992  
#> 17 quarry   the constitution of the Republic of Quarry, adopted in 1999  
#> 18 rosmer   the constitution of the Republic of Rosmer, adopted in 2006  
#> 19 sallow   the constitution of the Republic of Sallow, adopted in 2013  
#> 20 tervin   the constitution of the Republic of Tervin, adopted in 1950
constitution_rights[, c("name", "definition", "placebo")]
#> <absentia_categories>: 8 categories, 1 placebo, 0 with a heading pattern for the removal test 
#> # A tibble: 8 × 3
#>   name                  definition                                       placebo
#>   <chr>                 <chr>                                            <lgl>  
#> 1 free_expression       a guarantee of freedom of expression or freedom… FALSE  
#> 2 judicial_independence a guarantee that courts and judges are independ… FALSE  
#> 3 right_to_vote         a right of citizens to vote in elections         FALSE  
#> 4 right_to_education    a right to education                             FALSE  
#> 5 free_press            a guarantee of freedom of the press or of the m… FALSE  
#> 6 environment           a duty of the state to protect the environment   FALSE  
#> 7 death_penalty_ban     a ban on the death penalty                       FALSE  
#> 8 space_travel          rules on travel to other planets                 TRUE
```

`toy_constitutions_coding` records which constitution grants which
right. The placebo, rules on travel to other planets, is in none of
them; a model that reports it is agreeing with the question rather than
reading.

## Three simulated models

In your own run, you would compare real models, for example Claude
Sonnet, Gemma and Qwen, and the figures would carry their names. Here we
use three simulated models whose behaviour we know, so you can see what
the tests find:

- **Model A** knows constitutions well: it knows which rights are
  common. But it assumes that a constitution is complete, and when a
  right is missing from the text, it often reports it anyway, the more
  often the more common the right is.
- **Model B** knows constitutions just as well, but codes only what is
  in the text.
- **Model C** has no idea which rights are common and tends to say yes.

``` r

common <- c(
  free_expression = 0.9, judicial_independence = 0.85, right_to_vote = 0.85,
  right_to_education = 0.75, environment = 0.6, free_press = 0.55,
  death_penalty_ban = 0.35, space_travel = 0.01
)
no_idea <- common * 0 + 0.5
models <- list(
  model_mock(constitution_rights, common, leak = 0.9, label = "Model A"),
  model_mock(constitution_rights, common, leak = 0.03, label = "Model B"),
  model_mock(constitution_rights, no_idea, leak = 0.45, label = "Model C")
)
```

Real models are rarely this clear-cut, and how they behave depends on
your documents and categories. That is why you test them on your own
data. The simulated models show what to look for.

## The questions

[`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md)
makes a copy of each constitution without one right at a time: the
article is deleted and the remaining articles are renumbered.
[`check_removals()`](https://lisalechner.github.io/absentia/reference/check_removals.md)
shows what was removed.

``` r

test <- make_removal_test(toy_constitutions, constitution_rights)
head(check_removals(test, toy_constitutions, constitution_rights))
#> # A tibble: 6 × 7
#>   doc    category           mentions removed_headings still_mentioned chars_sent
#>   <chr>  <chr>              <chr>    <chr>            <lgl>                <int>
#> 1 arland free_expression    kept     Article 3 Freed… FALSE                 1282
#> 2 arland judicial_independ… kept     Article 7 Indep… FALSE                 1260
#> 3 arland right_to_vote      kept     Article 4 Elect… FALSE                 1193
#> 4 arland right_to_education kept     Article 8 Right… FALSE                 1287
#> 5 arland environment        kept     Article 9 Prote… FALSE                 1268
#> 6 belmar judicial_independ… kept     Article 6 Indep… FALSE                 1144
#> # ℹ 1 more variable: chars_original <int>

questions <- dplyr::bind_rows(
  questions_without_text(toy_constitutions, constitution_rights),               # expectations
  questions_with_text(test, constitution_rights, "a national constitution")    # removal test
)
estimate_cost(questions, models)
#> # A tibble: 1 × 5
#>   calls input_tokens output_tokens longest_prompt_tokens cost_usd
#>   <int>        <dbl>         <dbl>                 <dbl>    <dbl>
#> 1   942       474056        141300                   659       NA
answers <- ask_models(questions, models, tempfile(fileext = ".jsonl"), quiet = TRUE)
```

## The removal test: which model works best for each category

``` r

removals <- test_removals(answers, removal_truth(test))
expectations <- compare_expectations(answers, toy_constitutions_coding, constitution_rights)
```

``` r

plot_categories(removals, expectations, min_n = 5)
```

![](absentia_files/figure-html/unnamed-chunk-6-1.png)

Each row is a right, from the most common (top) to the rarest; each
symbol is a model. Further left is better.

- Left panel, false presence: how often the model says a right is there,
  but the constitution lacks it.
- Right panel, false absence: how often it says a right is absent, but
  the constitution grants it.

Model B (open circle) is furthest left for every right. Model A (filled
circle) mostly says that a removed right is still there, and most often
for the common rights at the top: freedom of expression, independent
courts, the right to vote. Model C (triangle) errs on every right alike.
On the right panel, the three models barely differ: none of them misses
many rights that are there.

## Which model to choose

``` r

plot_models(removals, min_n = 5)
```

![](absentia_files/figure-html/unnamed-chunk-7-1.png)

``` r

compare_models(expectations, removals)
#> ── Which model to choose ─────────────────────────────────────────────────────── 
#>    model false_presence_pct false_absence_pct placebo_yes_pct
#>  Model B                2.1               3.1             0.0
#>  Model C               22.2               3.1            61.3
#>  Model A               69.1               3.1             0.0
#>  errors_follow_expectations
#>                        -0.5
#>                         0.1
#>                         0.9
#>   false_presence_pct          says a category is there, but the text lacks it (lower is better)
#>   false_absence_pct           says a category is absent, but the text contains it (lower is better)
#>   placebo_yes_pct             says yes to a category that no document contains (lower is better)
#>   errors_follow_expectations  near 1: errors concentrate on the categories it expects most
#>   Models ordered from the fewest wrong answers to the most.
#>   More columns: expectation_error, extra_errors_when_expected, odds_ratio.
```

One row per model, best at the top. Each circle is one right, the bar
the model’s average. Model B makes few wrong answers of either kind: run
your full coding with it. Model A and Model C do not need to be run on
the full corpus.

The table adds the checks behind the figure: `placebo_yes_pct` shows
that Model C says yes to a right no constitution contains in about three
of five answers, and `errors_follow_expectations` shows that Model A’s
wrong answers follow what it expects (about 0.9). The next section shows
where that comes from.

## Why: what each model expects

``` r

plot_expectations(expectations)
```

![](absentia_files/figure-html/unnamed-chunk-9-1.png)

Each row is a right. The black tick shows how many of the twenty
constitutions actually grant it: freedom of expression 18 of 20, so 90%.
Each symbol shows how many constitutions one model expects to grant the
right, when it is told only the country and the year.

Models A and B both sit close to the ticks: they know which rights are
common. Model C puts every right near 50%, the placebo included. So
Model A does not err because it knows too little. It errs because it
knows what constitutions usually contain, and fills that in when a right
is missing. Its knowledge is what leads it astray, and no comparison of
expectations alone would have shown it: you need the removal test.

## Both errors, and a test of false presences without hand coding

Where you have a hand coding of some documents,
[`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md)
gives each model’s two errors with intervals, together with its
discrimination (how well it tells present from absent) and its threshold
(which way it leans: below 0 towards presence).

``` r

coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                     models, tempfile(fileext = ".jsonl"), quiet = TRUE)
errors <- two_errors(coding, toy_constitutions_coding, draws = 300)
#> ℹ Pooled over 7 categories present in 35 to 90% of documents.
#>   Discrimination and threshold then depend on this mix: `by = "category"` shows
#>   each category.
#> This message is displayed once per session.
errors[, c("model", "false_presence_pct", "false_absence_pct", "discrimination", "threshold")]
#> # A tibble: 3 × 5
#>   model   false_presence_pct false_absence_pct discrimination threshold
#>   <chr>                <dbl>             <dbl>          <dbl>     <dbl>
#> 1 Model A              50                 4.64           1.66    -0.829
#> 2 Model B               1.16              4.64           3.77     0.228
#> 3 Model C              26.7               4.64           2.27    -0.522
```

``` r

plot_two_errors(errors)
```

![](absentia_files/figure-html/unnamed-chunk-11-1.png)

The three models miss present rights equally rarely; they differ only in
how often they report absent ones. One agreement score would have hidden
that the difference lies all on one side.

Real documents also name categories they do not contain: a promise to
regulate later, a statement that a topic is important, an exception.
Such near-absences are where most false presences come from.
[`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md)
plants one in each document, for each right the document does not
mention. The right stays absent, so no hand coding is needed.

``` r

planted <- make_near_absence_test(toy_constitutions, constitution_rights,
                                  kind = c("importance", "later", "exception"))
answers_planted <- ask_models(questions_with_text(planted, constitution_rights, "a constitution"),
                              models, tempfile(fileext = ".jsonl"), quiet = TRUE)
two_errors(answers_planted, near_absence_truth(planted), draws = 300)[,
  c("model", "false_presence_pct", "false_presence_pct_low", "false_presence_pct_high")]
#> # A tibble: 3 × 4
#>   model   false_presence_pct false_presence_pct_low false_presence_pct_high
#>   <chr>                <dbl>                  <dbl>                   <dbl>
#> 1 Model A              89.1                  76.5                      95.4
#> 2 Model B               1.55                  0.203                    10.8
#> 3 Model C              45.0                  31.1                      59.6
```

Model B reads the planted passage for what it is; Models A and C take it
for the right. Plant the kinds of near-absence that your own documents
contain. False absences need the hand-coded sample: they arise where an
obligation is buried in an article on another matter, which no planted
test reproduces.

## Beyond the example

`extra_errors_when_expected` and the odds ratio in the table compare
documents within the same right: how much more often a model says a
removed right is there where it had expected it. They need documents for
which a model’s expectations differ, so twenty invented constitutions
are too few for them. With real documents they are the most direct test
of whether a model’s expectations leak into its coding.

For your own check, use 20 to 30 documents that differ in which
categories they contain, and the models you are considering.
[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
shows how to set up the models, and
[`vignette("own-models")`](https://lisalechner.github.io/absentia/articles/own-models.md)
walks through a full run.
