# A simulated model with known expectations

Use `model_mock()` to try the package, or to test your own pipeline,
without a model server or an API key. You set what the simulated model
believes, and how strongly those beliefs leak into its reading, and can
then check that the measures find exactly that.

## Usage

``` r
model_mock(
  categories,
  beliefs,
  leak = 0.5,
  fooled = leak,
  seed = 1,
  label = "mock"
)
```

## Arguments

- categories:

  Output of
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md);
  the `heading` patterns let the mock "find" a category in a text.

- beliefs:

  A named vector: for each category, the share of documents (0 to 1) the
  mock believes contain it. Categories not named get 0.5.

- leak:

  How strongly beliefs leak into reading, from 0 (reads perfectly) to 1.

- fooled:

  Probability (0 to 1) that the mock takes a planted near-absence for
  the category itself, a false presence. Defaults to `leak`.

- seed:

  Random seed. The mock draws its random numbers with
  [`withr::with_seed()`](https://withr.r-lib.org/reference/with_seed.html),
  so the random seed of your session stays unchanged.

- label:

  The model's name in tables and figures.

## Value

An object of class `absentia_model`.

## Details

The simulated model holds a belief for every document and category: your
`beliefs` value plus a small random amount for each document. Asked
without the text, it reports that belief. Asked with the text, it finds
a category when the category's `heading` pattern occurs in the text;
when it does not, it still says the category is present with probability
`leak` times its belief. A category named only in a passage planted by
[`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md)
is taken for present with probability `fooled`.

## Note

Ask the questions without text before the questions with text, in the
same session, so that the mock remembers its beliefs about each
document.

## Examples

``` r
model_mock(constitution_rights, beliefs = c(free_expression = 0.95, free_press = 0.7))
#> <absentia_model> mock 
#>   provider: mock
#>   leak: 0.5
#>   fooled: 0.5
#>   seed: 1
```
