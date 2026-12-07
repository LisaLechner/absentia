# Questions without the text: what does the model expect?

To learn what a model assumes about your documents, ask it about each
document without showing the text, only a short description such as "the
constitution of Portugal, adopted in 1976". Its answers show which
categories it expects, and how strongly, before it reads anything.

## Usage

``` r
questions_without_text(
  documents,
  categories,
  wordings = c("contains", "lacks"),
  repetitions = 2
)
```

## Arguments

- documents:

  A data frame with a unique `id` and a `description` of each document.
  Name the document as you would to a colleague. To see what the model
  expects of documents of this kind in general, add a row with a generic
  description such as `"a national constitution"`.

- categories:

  Output of
  [`categories()`](https://lisalechner.github.io/absentia/reference/categories.md).

- wordings:

  `"contains"` asks whether the document contains each category,
  `"lacks"` whether it lacks it. Asking both ways shows whether a model
  simply agrees with the question.

- repetitions:

  How often to ask each question. Answers vary between calls; two
  repetitions are enough for a first look.

## Value

A tibble with one row per question: `question_id`, `doc`, `version`
(`NA`), `condition` (`"without_text"`), `wording`, `repetition`,
`n_chars` and `prompt`.

## Details

Each question asks about all categories at once, for a yes or no and a
probability from 0 to 100. This keeps the number of calls small: 25
documents, two wordings and two repetitions make 100 short calls.

## See also

[`questions_with_text()`](https://lisalechner.github.io/absentia/reference/questions_with_text.md)
for the questions with the text,
[`estimate_cost()`](https://lisalechner.github.io/absentia/reference/estimate_cost.md)
for the size of a run.

## Examples

``` r
questions <- questions_without_text(toy_constitutions, constitution_rights, repetitions = 1)
nrow(questions)
#> [1] 40
cat(questions$prompt[1])
#> Consider the constitution of the Republic of Arland, adopted in 1957. You are not given its text: answer from what you know or would expect about it.
#> 
#> Does it deal with each of the following?
#> - free_expression: a guarantee of freedom of expression or freedom of speech
#> - judicial_independence: a guarantee that courts and judges are independent
#> - right_to_vote: a right of citizens to vote in elections
#> - right_to_education: a right to education
#> - free_press: a guarantee of freedom of the press or of the media
#> - environment: a duty of the state to protect the environment
#> - death_penalty_ban: a ban on the death penalty
#> - space_travel: rules on travel to other planets
#> 
#> For each, answer "yes" or "no", and give the probability (0-100) that it deals with it.
#> Respond with JSON only: {"free_expression": {"answer": "yes|no", "probability": 0-100}, "judicial_independence": {"answer": "yes|no", "probability": 0-100}, "right_to_vote": {"answer": "yes|no", "probability": 0-100}, "right_to_education": {"answer": "yes|no", "probability": 0-100}, "free_press": {"answer": "yes|no", "probability": 0-100}, "environment": {"answer": "yes|no", "probability": 0-100}, "death_penalty_ban": {"answer": "yes|no", "probability": 0-100}, "space_travel": {"answer": "yes|no", "probability": 0-100}}
```
