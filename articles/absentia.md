# Get started

Suppose you want to code which constitutions guarantee freedom of the
press, the right to vote or a ban on the death penalty, and you plan to
let a language model do the coding. Before you send hundreds of
constitutions to several models, check what each model assumes about
constitutions, and whether those assumptions show up in its answers.
This article walks through that check.

It uses twenty invented constitutions and two simulated models, so it
runs without a model server or an API key. With real models, you replace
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
- A **false presence** is a category the model reports although it is
  not in the text; a **false absence** is a category it misses although
  it is there.
- Expectations **leak** when false presences are more frequent where the
  model expected the category.

## The documents and the categories

``` r

library(absentia)
toy_constitutions[, c("id", "description")]
#>          id                                                   description
#> 1    arland   the constitution of the Republic of Arland, adopted in 1957
#> 2    belmar   the constitution of the Republic of Belmar, adopted in 1964
#> 3    corvia   the constitution of the Republic of Corvia, adopted in 1971
#> 4   dunmore  the constitution of the Republic of Dunmore, adopted in 1978
#> 5    estrel   the constitution of the Republic of Estrel, adopted in 1985
#> 6  falmouth the constitution of the Republic of Falmouth, adopted in 1992
#> 7    gorran   the constitution of the Republic of Gorran, adopted in 1999
#> 8    hallis   the constitution of the Republic of Hallis, adopted in 2006
#> 9     ister    the constitution of the Republic of Ister, adopted in 2013
#> 10   jorvik   the constitution of the Republic of Jorvik, adopted in 1950
#> 11    kelda    the constitution of the Republic of Kelda, adopted in 1957
#> 12    lunor    the constitution of the Republic of Lunor, adopted in 1964
#> 13   marrow   the constitution of the Republic of Marrow, adopted in 1971
#> 14  norvane  the constitution of the Republic of Norvane, adopted in 1978
#> 15   ostrel   the constitution of the Republic of Ostrel, adopted in 1985
#> 16   pellan   the constitution of the Republic of Pellan, adopted in 1992
#> 17   quarry   the constitution of the Republic of Quarry, adopted in 1999
#> 18   rosmer   the constitution of the Republic of Rosmer, adopted in 2006
#> 19   sallow   the constitution of the Republic of Sallow, adopted in 2013
#> 20   tervin   the constitution of the Republic of Tervin, adopted in 1950
constitution_rights[, c("name", "definition", "placebo")]
#> <absentia_categories>: 8 categories, 1 placebo, 0 with a heading pattern for the removal test 
#>                    name
#> 1       free_expression
#> 2 judicial_independence
#> 3         right_to_vote
#> 4    right_to_education
#> 5            free_press
#> 6           environment
#> 7     death_penalty_ban
#> 8          space_travel
#>                                                  definition placebo
#> 1 a guarantee of freedom of expression or freedom of speech   FALSE
#> 2        a guarantee that courts and judges are independent   FALSE
#> 3                  a right of citizens to vote in elections   FALSE
#> 4                                      a right to education   FALSE
#> 5       a guarantee of freedom of the press or of the media   FALSE
#> 6            a duty of the state to protect the environment   FALSE
#> 7                                a ban on the death penalty   FALSE
#> 8                          rules on travel to other planets    TRUE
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
  questions_without_text(toy_constitutions, constitution_rights),               # presumptions
  questions_with_text(test, constitution_rights, "a national constitution")    # removal test
)
estimate_cost(questions, models)
#> # A tibble: 1 × 5
#>   calls input_tokens output_tokens longest_prompt_tokens cost_usd
#>   <int>        <dbl>         <dbl>                 <dbl>    <dbl>
#> 1   942       474056        141300                   659       NA
answers <- ask_models(questions, models, tempfile(fileext = ".jsonl"), quiet = TRUE)
```

## Step 1: which model works best for each category

``` r

removals <- test_removals(answers, removal_truth(test))
expectations <- compare_expectations(answers, toy_constitutions_coding, constitution_rights)
plot_categories(removals, expectations, min_n = 5)
```

![](absentia_files/figure-html/unnamed-chunk-5-1.png)

Each row is a right, from the most common (top) to the rarest; each
symbol is a model. Further left is better.

- Left panel: how often the model says a right is there, although the
  constitution lacks it.
- Right panel: how often it says a right is not there, although the
  constitution grants it.

Model B (open circle) is furthest left for every right. Model A (filled
circle) says that missing rights are there in most cases, and most often
for the common rights at the top: freedom of expression, independent
courts, the right to vote. Model C (triangle) errs on every right alike.
On the right panel, the three models barely differ: none of them misses
many rights that are there.

## Step 2: which model to choose

``` r

plot_models(removals, min_n = 5)
```

![](absentia_files/figure-html/unnamed-chunk-6-1.png)

``` r

compare_models(expectations, removals)
#> ── Which model to choose ─────────────────────────────────────────────────────── 
#>    model says_yes_but_absent_pct says_no_but_there_pct placebo_yes_pct
#>  Model B                     2.1                   3.1             0.0
#>  Model C                    22.2                   3.1            56.2
#>  Model A                    69.1                   3.1             0.0
#>  expectation_error errors_follow_expectations extra_errors_when_expected
#>                2.1                       -0.5                        8.1
#>               24.6                        0.1                       13.4
#>                2.1                        0.9                       12.9
#>  odds_ratio odds_ratio_low odds_ratio_high
#>          NA             NA              NA
#>         2.1            1.1             4.1
#>         1.8            0.7             4.6
#>   Ordered from the fewest wrong answers to the most.
#>   says_yes_but_absent_pct: reports a category the text lacks (false
#>   presence). says_no_but_there_pct: misses a category the text contains
#>   (false absence). placebo_yes_pct: says yes to a category no document
#>   has. Lower is better for all three. errors_follow_expectations near
#>   1, or extra_errors_when_expected well above 0: the model fills in
#>   what it expects, so its wrong reports concentrate on common
#>   categories.
```

One row per model, best at the top. Each circle is one right, the bar
the model’s average. Model B makes few wrong answers of either kind: run
your full coding with it. Model A and Model C do not need to be run on
the full corpus.

The table adds the checks behind the figure: `placebo_yes_pct` shows
that Model C says yes to a right no constitution contains in about half
of its answers, and `errors_follow_expectations` shows that Model A’s
wrong answers follow what it expects (about 0.9). Step 3 shows where
that comes from.

## Step 3: why, what each model presumes

``` r

plot_expectations(expectations)
#> Warning: Removed 1 row containing missing values or values outside the scale range
#> (`geom_segment()`).
#> Removed 1 row containing missing values or values outside the scale range
#> (`geom_segment()`).
```

![](absentia_files/figure-html/unnamed-chunk-7-1.png)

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

## Beyond the example

`extra_errors_when_expected` and the odds ratio in the table compare
documents within the same right: how much more often a model reports a
missing right where it had expected it. They need documents for which a
model’s expectations differ, so twenty invented constitutions are too
few for them. With real documents they are the most direct test: in our
study of 507 trade agreements, Claude Sonnet 5.5 had about six times the
odds of reporting a missing provision where it had expected it.

For your own check, use 20 to 30 documents that differ in which
categories they contain, and the models you are considering.
