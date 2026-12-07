# Get started

This walk-through uses six invented trade agreements and two simulated
models, so it runs without a model server. With real models, replace
[`model_mock()`](https://lisalechner.github.io/absentia/reference/models.md)
by
[`model_ollama()`](https://lisalechner.github.io/absentia/reference/models.md),
[`model_anthropic()`](https://lisalechner.github.io/absentia/reference/models.md)
or
[`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md);
nothing else changes.

``` r

library(absentia)
toy_agreements[, c("id", "description")]
#>     id                                                          description
#> 1 toy1   the free trade agreement between Arland and Belmar, signed in 1998
#> 2 toy2  the free trade agreement between Corvia and Dunmore, signed in 2004
#> 3 toy3 the free trade agreement between Estrel and Falmouth, signed in 2011
#> 4 toy4   the free trade agreement between Gorran and Hallis, signed in 1995
#> 5 toy5    the free trade agreement between Ister and Jorvik, signed in 2008
#> 6 toy6     the free trade agreement between Kelda and Lunor, signed in 2015
desta_core[, c("name", "pattern", "placebo")]
#> <absentia_provisions>: 10 provisions, 1 placebo, 9 with a pattern for the deletion test 
#> # A tibble: 10 × 3
#>    name                    pattern                                       placebo
#>    <chr>                   <chr>                                         <lgl>  
#>  1 dispute_settlement      disput|arbitrat                               FALSE  
#>  2 safeguards              safeguard                                     FALSE  
#>  3 anti_dumping            dumping                                       FALSE  
#>  4 subsidies               subsid|state aid                              FALSE  
#>  5 sps                     sanitary                                      FALSE  
#>  6 tbt                     technical barriers|technical regulation|stan… FALSE  
#>  7 ipr_substantive         intellectual property                         FALSE  
#>  8 procurement_substantive procurement                                   FALSE  
#>  9 services_substantive    services                                      FALSE  
#> 10 space_mining            NA                                            TRUE
```

Two simulated models: one that knows the true shares and lets that
knowledge leak into reading, and one that has no idea what is usual but
reads carefully.

``` r

priors <- setNames(c(desta_core_shares$share / 100, 0.01), desta_core$name)
models <- list(model_mock(desta_core, priors, leak = 0.6, label = "knows, leaks"),
               model_mock(desta_core, priors * 0 + 0.5, leak = 0.05, label = "guesses, reads"))
```

## Step 0 and step 1 in one run

``` r

ab <- ablate_docs(toy_agreements, desta_core)
head(ablation_report(ab, toy_agreements))
#> # A tibble: 6 × 6
#>   doc   provision          mentions removed            chars_sent chars_original
#>   <chr> <chr>              <chr>    <chr>                   <int>          <int>
#> 1 toy1  dispute_settlement keep     Article 5 Settlem…       1109           1331
#> 2 toy1  safeguards         keep     Article 3 Bilater…       1030           1331
#> 3 toy1  anti_dumping       keep     Article 4 Anti-du…       1188           1331
#> 4 toy2  dispute_settlement keep     Article 8 Settlem…       1538           1761
#> 5 toy2  safeguards         keep     Article 3 Bilater…       1459           1761
#> 6 toy2  anti_dumping       keep     Article 4 Anti-du…       1617           1761
items <- dplyr::bind_rows(expectation_items(toy_agreements, desta_core, reps = 2),
                          reading_items(ab, desta_core, "a trade agreement"))
estimate_load(items, models = 2, price_in = 3, price_out = 15)
#> # A tibble: 1 × 5
#>   calls tokens_in tokens_out longest_prompt_tokens  cost
#>   <dbl>     <dbl>      <dbl>                 <dbl> <dbl>
#> 1   196    160978      29400                  1050 0.924
ans <- ask_models(items, models, tempfile(fileext = ".jsonl"), quiet = TRUE)
```

## What the models expect

``` r

prof <- presumption_profile(ans, desta_core_shares, desta_core)
prof$by_model
#> # A tibble: 2 × 6
#>   model            bias error ranking placebo_yes consistency
#>   <chr>           <dbl> <dbl>   <dbl>       <dbl>       <dbl>
#> 1 guesses, reads -9.4    30.4  -0.433       54.2         66.7
#> 2 knows, leaks   -0.252   8.9   0.883        4.17        65.8
plot_presumptions(prof)
```

![](absentia_files/figure-html/unnamed-chunk-5-1.png)

The first model’s expectations sit on the true shares; the second
model’s do not, and it says yes to the placebo.

## Whether the expectation leaks

``` r

dt <- disguise_test(ans, ablation_truth(ab))
dt$rates
#> # A tibble: 2 × 5
#>   model          false_presence n_absent false_absence n_present
#>   <chr>                   <dbl>    <int>         <dbl>     <int>
#> 1 guesses, reads           3.23       62          4.84        62
#> 2 knows, leaks            53.2        62          4.84        62
dt$leak[, c("model", "difference_pp", "odds_ratio", "between_r")]
#> # A tibble: 2 × 4
#>   model          difference_pp odds_ratio between_r
#>   <chr>                  <dbl>      <dbl>     <dbl>
#> 1 guesses, reads          8.01      NA       -0.406
#> 2 knows, leaks           20.8        2.84     0.819
plot_disguise(dt, min_n = 3)
```

![](absentia_files/figure-html/unnamed-chunk-6-1.png)

The model with the better expectations is the worse reader: it claims
removed provisions far more often, and most often where it expected
them. Choosing a model by how well it knows the field would pick the
wrong one.
