# The answer key of a near-absence test

Every planted category is absent (`present = FALSE`,
`source = "planted"`). Pass it as `truth` to
[`two_errors()`](https://lisalechner.github.io/absentia/reference/two_errors.md).

## Usage

``` r
near_absence_truth(test)
```

## Arguments

- test:

  Output of
  [`make_near_absence_test()`](https://lisalechner.github.io/absentia/reference/make_near_absence_test.md).

## Value

A tibble: `doc`, `version`, `category`, `present`, `source` and
`mentions` (the kind of near-absence).
