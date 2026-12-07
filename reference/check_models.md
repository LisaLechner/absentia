# Does each model answer?

Sends each model one short question and reports whether it answered, how
long it took and, if not, why: a missing API key, a model that is not
installed, a server that is not running. Run it once after setting up
your models (see
[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)),
before you build the questions. A failed check costs nothing;
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
would stop at the same problem.

## Usage

``` r
check_models(models)
```

## Arguments

- models:

  A model (see
  [models](https://lisalechner.github.io/absentia/reference/models.md))
  or a list of models.

## Value

A tibble with one row per model, invisibly: `model`, `answers` (`TRUE`
or `FALSE`), `seconds` and `problem` (`NA` if the model answered).

## See also

[models](https://lisalechner.github.io/absentia/reference/models.md) to
describe the models,
[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
to install them.

## Examples

``` r
check_models(model_mock(constitution_rights, c(free_expression = 0.95), label = "Mock"))
#> ✔ Mock answers (0 s).
```
