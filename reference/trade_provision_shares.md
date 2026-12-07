# How common the core provisions are in trade agreements

The share of the 507 DESTA base treaties with an English, readable text
that contain each of the
[trade_provisions](https://lisalechner.github.io/absentia/reference/trade_provisions.md)
(for intellectual property, procurement and services: substantive
provisions only). Use it as `truth` in
[`compare_expectations()`](https://lisalechner.github.io/absentia/reference/compare_expectations.md)
when your trade agreements come from this population.

## Usage

``` r
trade_provision_shares
```

## Format

A tibble: `category`, `share` (in percent) and `n` (number of treaties).

## Source

Computed by the package author from the Design of Trade Agreements
(DESTA) database, <https://www.designoftradeagreements.org>: Dür, A.,
Baccini, L. and Elsig, M. (2014). The design of international trade
agreements: introducing a new dataset. Review of International
Organizations 9(3), 353-375.
[doi:10.1007/s11558-013-9179-8](https://doi.org/10.1007/s11558-013-9179-8)
. Only these aggregate shares are included, not the DESTA data
themselves.
