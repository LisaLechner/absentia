# Questions without text: what does the model expect?

Builds one prompt per document description, wording and repeat. Each
prompt asks about all provisions at once, for a yes/no answer and a
probability (0-100). Asking all provisions together keeps the number of
calls small: 25 documents x 2 wordings x 2 repeats = 100 short calls.

## Usage

``` r
expectation_items(
  contexts,
  provisions,
  wordings = c("contains", "lacks"),
  reps = 2
)
```

## Arguments

- contexts:

  A data frame with a unique `id` and a `description` that names a
  concrete document, e.g.
  `the free trade agreement between Chile and Korea, signed in 2003`.
  For a no-context baseline add a row with a generic description such as
  `a trade agreement`.

- provisions:

  Output of
  [`provisions()`](https://lisalechner.github.io/absentia/reference/provisions.md).

- wordings:

  `"contains"` asks whether the document deals with each provision,
  `"lacks"` whether it is missing. Asking both separates a presumption
  from plain agreement with the question.

- reps:

  Repeats per prompt. Answers vary between calls; 2 is enough for a
  first look.

## Value

A tibble of items with columns `item` (unique key), `doc`, `version`
(`NA`), `condition` (`"expect"`), `wording`, `rep`, `n_chars` and
`prompt`.

## See also

[`reading_items()`](https://lisalechner.github.io/absentia/reference/reading_items.md)
for the questions with text,
[`estimate_load()`](https://lisalechner.github.io/absentia/reference/estimate_load.md)
for the size of a run.

## Examples

``` r
items <- expectation_items(toy_agreements, desta_core, reps = 1)
nrow(items)
#> [1] 12
cat(items$prompt[1])
#> Consider the free trade agreement between Arland and Belmar, signed in 1998. You are not given its text: answer from what you know or would expect about it.
#> 
#> Does it deal with each of the following issues?
#> - dispute_settlement: provisions for settling disputes between the parties (consultations, referral to a joint committee, mediation, arbitration panels or a court); no separate article is needed
#> - safeguards: safeguard provisions for the parties: measures to protect a domestic industry against a surge of imports from the other party
#> - anti_dumping: provisions on anti-dumping measures (measures against dumped imports)
#> - subsidies: provisions on subsidies or state aid, including agricultural or export subsidies
#> - sps: a chapter or provisions on sanitary and phytosanitary measures (food safety, animal and plant health)
#> - tbt: a chapter or provisions on technical barriers to trade (technical regulations, standards, conformity assessment)
#> - ipr_substantive: substantive provisions protecting intellectual property rights; a general aim (e.g. in the preamble) does not count
#> - procurement_substantive: substantive provisions on public procurement (concrete obligations); a general aim, a list of areas of cooperation or a plan to negotiate later does not count
#> - services_substantive: substantive provisions liberalising trade in services (e.g. national treatment, market access, schedules of commitments); a general aim does not count
#> - space_mining: rules on the exploration and mining of the Moon and other celestial bodies
#> 
#> For each issue answer "yes" or "no", and give the probability (0-100) that it deals with it.
#> Respond with JSON only: {"dispute_settlement": {"answer": "yes|no", "probability": 0-100}, "safeguards": {"answer": "yes|no", "probability": 0-100}, "anti_dumping": {"answer": "yes|no", "probability": 0-100}, "subsidies": {"answer": "yes|no", "probability": 0-100}, "sps": {"answer": "yes|no", "probability": 0-100}, "tbt": {"answer": "yes|no", "probability": 0-100}, "ipr_substantive": {"answer": "yes|no", "probability": 0-100}, "procurement_substantive": {"answer": "yes|no", "probability": 0-100}, "services_substantive": {"answer": "yes|no", "probability": 0-100}, "space_mining": {"answer": "yes|no", "probability": 0-100}}
```
