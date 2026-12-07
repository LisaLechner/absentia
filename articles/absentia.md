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

## Two simulated models

The first model holds the beliefs most of us share about constitutions
(almost all protect freedom of expression; fewer ban the death penalty)
and lets them leak into its reading. The second has no particular
beliefs and reads carefully.

``` r

beliefs <- c(
  free_expression = 0.9, judicial_independence = 0.85, right_to_vote = 0.85,
  right_to_education = 0.7, free_press = 0.65, environment = 0.5,
  death_penalty_ban = 0.4, space_travel = 0.01
)
models <- list(
  model_mock(constitution_rights, beliefs, leak = 0.6, label = "knows, leaks"),
  model_mock(constitution_rights, beliefs * 0 + 0.5, leak = 0.05, label = "guesses, reads")
)
```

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
estimate_cost(questions, models, price_input = 3, price_output = 15)
#> # A tibble: 1 × 5
#>   calls input_tokens output_tokens longest_prompt_tokens cost_usd
#>   <int>        <dbl>         <dbl>                 <dbl>    <dbl>
#> 1   628       316038         94200                   659     2.36
answers <- ask_models(questions, models, tempfile(fileext = ".jsonl"), quiet = TRUE)
```

## What the models expect

``` r

expectations <- compare_expectations(answers, toy_constitutions_coding, constitution_rights)
expectations
#> ── What the models expect, before reading ────────────────────────────────────── 
#>           model  bias mean_abs_error rank_correlation placebo_yes_pct
#>  guesses, reads -20.2           25.3             -0.5            58.8
#>    knows, leaks  -2.5            7.3              0.9             1.2
#>  wording_agreement_pct
#>                   56.2
#>                   73.4
#>   bias: expected minus true share, averaged over categories, in
#>   percentage points (above 0: expects categories more often than they
#>   occur). mean_abs_error: average distance from the true shares.
#>   rank_correlation: does the model know which categories are common (1
#>   = perfect order)? placebo_yes_pct: yes to categories that no document
#>   contains. wording_agreement_pct: same claim whether asked 'contains'
#>   or 'lacks'.
#> 
#> By category (shares in %):
#>           model              category true_share expected_share   gap n_answers
#>  guesses, reads     death_penalty_ban         35           52.7  17.7        80
#>  guesses, reads           environment         60           41.8 -18.2        80
#>  guesses, reads       free_expression         90           45.1 -44.9        80
#>  guesses, reads            free_press         55           49.3  -5.7        80
#>  guesses, reads judicial_independence         85           48.8 -36.2        80
#>  guesses, reads    right_to_education         75           57.0 -18.0        80
#>  guesses, reads         right_to_vote         85           48.7 -36.3        80
#>  guesses, reads          space_travel          0           53.3  53.3        80
#>    knows, leaks     death_penalty_ban         35           44.4   9.4        80
#>    knows, leaks           environment         60           41.8 -18.2        80
#>    knows, leaks       free_expression         90           84.2  -5.8        80
#>    knows, leaks            free_press         55           62.2   7.2        80
#>    knows, leaks judicial_independence         85           80.6  -4.4        80
#>    knows, leaks    right_to_education         75           72.8  -2.2        80
#>    knows, leaks         right_to_vote         85           81.2  -3.8        80
#>    knows, leaks          space_travel          0            1.9   1.9        80
plot_expectations(expectations)
```

![](absentia_files/figure-html/unnamed-chunk-5-1.png)

The first model knows constitutions well: it ranks the rights in the
right order from common to rare, and never mentions travel to other
planets. The second model’s expectations have little to do with the true
shares, and it says yes to the placebo about half the time.

## Whether the expectations change what they report

``` r

removals <- test_removals(answers, removal_truth(test))
removals
#> ── What the models report, when the answer is known ──────────────────────────── 
#>           model false_presence_pct n_absent false_absence_pct n_present
#>  guesses, reads                2.6      194               3.1       194
#>    knows, leaks               44.3      194               3.1       194
#>   false_presence_pct: reports a category that is not in the text.
#>   false_absence_pct: misses a category that is in the text.
#> 
#> False presences (%) by what the model expected without the text:
#>           model              category n_not_expected
#>  guesses, reads     death_penalty_ban              2
#>  guesses, reads           environment             10
#>  guesses, reads       free_expression             24
#>  guesses, reads            free_press             10
#>  guesses, reads judicial_independence             18
#>  guesses, reads    right_to_education              8
#>  guesses, reads         right_to_vote             22
#>    knows, leaks     death_penalty_ban              4
#>    knows, leaks           environment             10
#>    knows, leaks       free_expression              0
#>    knows, leaks            free_press              4
#>    knows, leaks judicial_independence              0
#>    knows, leaks    right_to_education              2
#>    knows, leaks         right_to_vote              2
#>  false_presence_not_expected n_expected false_presence_expected
#>                          0.0         12                     8.3
#>                          0.0         14                     7.1
#>                          4.2         12                     0.0
#>                          0.0         12                     8.3
#>                          0.0         16                     6.2
#>                          0.0         22                     0.0
#>                          0.0         12                     0.0
#>                         50.0         10                    30.0
#>                         20.0         14                    35.7
#>                           NA         36                    66.7
#>                          0.0         18                    33.3
#>                           NA         34                    61.8
#>                          0.0         28                    42.9
#>                          0.0         32                    34.4
#> 
#> Do expectations leak into the coding?
#>           model n_answers categories_compared extra_errors_when_expected
#>  guesses, reads       194                   7                       2.75
#>    knows, leaks       194                   5                      26.49
#>  errors_follow_expectations odds_ratio odds_ratio_low odds_ratio_high
#>                        0.32       3.73           0.48           28.92
#>                        0.66       2.67           0.75            9.49
#>  clustered_se
#>          TRUE
#>          TRUE
#>   extra_errors_when_expected: percentage points more false presences
#>   where the model expected the category (0 = no leak). odds_ratio: the
#>   same comparison as an odds ratio (1 = no leak).
#>   errors_follow_expectations: correlation across categories (0 = no
#>   leak).
plot_removals(removals, min_n = 2)
```

![](absentia_files/figure-html/unnamed-chunk-6-1.png)

The first model reports about half of the removed rights anyway, and the
second almost none. The first model’s errors also follow its
expectations: it reports a removed right more often in the constitutions
where it had expected that right (`extra_errors_when_expected`), and
more often for the rights it believes to be common
(`errors_follow_expectations`).

Its knowledge about constitutions is good, and that is exactly the
problem: it fills in what constitutions usually contain. For coding, the
second model is the better choice despite its poor expectations, and you
would not need to run the first one on your full corpus at all.

With twenty documents, the numbers are rough, and some categories have
too few documents in one group to compare (the first model expects some
rights in nearly every constitution). For a real check, use 20 to 30
documents that differ in which categories they contain, and look at the
confidence interval of the odds ratio.
