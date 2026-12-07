# Step 1: does the expectation leak into reading?

Uses documents whose truth is known, best from a deletion test
([`ablate_docs()`](https://lisalechner.github.io/absentia/reference/ablate_docs.md)),
and the answers given about the same documents without text. A provision
that is absent but claimed is a false presence. The test asks whether
false presences are more frequent where the model expected the
provision, **within the same provision**, so that differences between
provisions cannot produce the result.

## Usage

``` r
disguise_test(answers, truth, threshold = 50)
```

## Arguments

- answers:

  Output of
  [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md),
  with answers with text (`read`) and, for the leak, without text
  (`expect`) about the same `doc`s.

- truth:

  Known presence:
  [`ablation_truth()`](https://lisalechner.github.io/absentia/reference/ablation_truth.md)
  (columns `doc`, `version`, `provision`, `present`), or a table of
  coded documents (`doc`, `provision`, `present`) when the documents
  were read unedited.

- threshold:

  The model "expects" a provision when its mean probability without text
  is at least this (default 50).

## Value

A list of class `absentia_disguise`:

- `rates`: per model the false presence and false absence rates with
  text;

- `by_provision`: per model and provision the false presence rate where
  the provision was expected and where it was not;

- `leak`: per model, **within provisions** (only provisions where the
  model expected the provision for some documents and not for others):
  the difference in false presence, expected minus not expected, in
  percentage points, and the odds ratio from a logit with provision and
  wording fixed effects (standard errors clustered by document when the
  'sandwich' package is installed); 0 and 1 mean no leak. And **between
  provisions** (`between_r`): the correlation of the mean expectation
  and the false presence rate across provisions, useful when a model
  expects each provision either always or never.

- `mentions`: false presence by whether mentions were kept or removed
  (if both were tested).

- `data`: the joined answers.

## See also

[`presumption_profile()`](https://lisalechner.github.io/absentia/reference/presumption_profile.md)
for step 0,
[`plot_disguise()`](https://lisalechner.github.io/absentia/reference/plot_disguise.md)
for the figure.

## Examples

``` r
priors <- setNames(desta_core_shares$share / 100, desta_core_shares$provision)
m <- model_mock(desta_core, priors, leak = 0.6)
ab <- ablate_docs(toy_agreements, desta_core)
items <- dplyr::bind_rows(expectation_items(toy_agreements, desta_core),
                          reading_items(ab, desta_core, "a trade agreement"))
ans <- ask_models(items, m, tempfile(), quiet = TRUE)
disguise_test(ans, ablation_truth(ab))
#> ── Disguise test (step 1: answers with text, truth known) ────────────────────── 
#> Error rates with text (%)
#> # A tibble: 1 × 5
#>   model false_presence n_absent false_absence n_present
#>   <chr>          <dbl>    <dbl>         <dbl>     <dbl>
#> 1 mock            53.2       62           4.8        62
#> 
#> False presence (%) where the provision is absent, by expectation without text
#> # A tibble: 9 × 6
#>   model provision          n_not_expected fp_not_expected n_expected fp_expected
#>   <chr> <chr>                       <dbl>           <dbl>      <dbl>       <dbl>
#> 1 mock  anti_dumping                    2              50          8        75  
#> 2 mock  dispute_settlement              0             NaN         10        60  
#> 3 mock  ipr_substantive                 2               0          2        50  
#> 4 mock  procurement_subst…              2               0          0       NaN  
#> 5 mock  safeguards                      0             NaN         10        80  
#> 6 mock  services_substant…              4               0          0       NaN  
#> 7 mock  sps                             0             NaN          8        37.5
#> 8 mock  subsidies                       2              50          6        66.7
#> 9 mock  tbt                             2              50          4        50  
#> 
#> Leak
#> Within provisions: difference in false presence (percentage points) and
#> odds ratio, expected vs not expected (0 and 1 = no leak), only
#> provisions with both kinds of cases. between_r: across provisions,
#> correlation of mean expectation and false presence.
#> # A tibble: 1 × 10
#>   model     n n_within provisions_within difference_pp odds_ratio lower upper
#>   <chr> <int>    <int>             <int>         <dbl>      <dbl> <dbl> <dbl>
#> 1 mock     62       28                 4          20.8       2.84  1.61     5
#>   clustered between_r
#>   <lgl>         <dbl>
#> 1 TRUE           0.82
```
