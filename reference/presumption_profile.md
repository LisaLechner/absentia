# Step 0: what does the model expect, and how far is that from the truth?

Compares the answers given without text with the true share of documents
that contain each provision.

## Usage

``` r
presumption_profile(answers, truth, provisions = NULL)
```

## Arguments

- answers:

  Output of
  [`read_answers()`](https://lisalechner.github.io/absentia/reference/read_answers.md)
  (rows with `condition == "expect"` are used).

- truth:

  Either a table of documents (`doc`, `provision`, `present`, with
  `present` `TRUE`/`FALSE` or 1/0): the true share is computed over the
  documents that were asked about. Or a table of shares (`provision`,
  `share`, 0-100), e.g.
  [desta_core_shares](https://lisalechner.github.io/absentia/reference/desta_core_shares.md),
  when the documents are a sample from a known population. Placebo
  provisions get a true share of 0.

- provisions:

  Optional, output of
  [`provisions()`](https://lisalechner.github.io/absentia/reference/provisions.md),
  to mark placebo provisions.

## Value

A list of class `absentia_profile`:

- `by_provision`: per model and provision the true share, the expected
  share (mean probability of presence without text), the share of
  "present" answers, and the gap (expected - true);

- `by_model`: per model the **bias** (mean gap: positive = expects too
  much), the **error** (mean absolute gap), the **ranking** (Spearman
  correlation of expected and true shares: does it know which provisions
  are common?), the **yes to placebos** and the **wording consistency**
  (share of answers where "contains" and "lacks" agree).

## See also

[`disguise_test()`](https://lisalechner.github.io/absentia/reference/disguise_test.md)
for step 1,
[`plot_presumptions()`](https://lisalechner.github.io/absentia/reference/plot_presumptions.md)
for the figure.

## Examples

``` r
priors <- setNames(desta_core_shares$share / 100, desta_core_shares$provision)
m <- model_mock(desta_core, priors)
ans <- ask_models(expectation_items(toy_agreements, desta_core), m, tempfile(), quiet = TRUE)
presumption_profile(ans, desta_core_shares, desta_core)
#> ── Presumption profile (step 0: answers without text) ────────────────────────── 
#> bias = mean(expected - true), error = mean |expected - true|, in
#> percentage points; ranking = does it know which provisions are common
#> (Spearman); placebo_yes and consistency in %.
#> # A tibble: 1 × 6
#>   model  bias error ranking placebo_yes consistency
#>   <chr> <dbl> <dbl>   <dbl>       <dbl>       <dbl>
#> 1 mock  -0.25   8.9    0.88        54.2        65.8
#> 
#> By provision
#> # A tibble: 10 × 6
#>    model provision               true_share expected   gap     n
#>    <chr> <chr>                        <dbl>    <dbl> <dbl> <dbl>
#>  1 mock  anti_dumping                  78.3     63.6 -14.7    24
#>  2 mock  dispute_settlement            92.3     90.7  -1.6    24
#>  3 mock  ipr_substantive               30.8     54.9  24.1    24
#>  4 mock  procurement_substantive       19.5     20.5   1      24
#>  5 mock  safeguards                    86       78.9  -7.1    24
#>  6 mock  services_substantive          31.8     41.5   9.7    24
#>  7 mock  space_mining                   0       52.9  52.9    24
#>  8 mock  sps                           67.9     72     4.1    24
#>  9 mock  subsidies                     74.3     67    -7.3    24
#> 10 mock  tbt                           61.7     51.2 -10.5    24
```
