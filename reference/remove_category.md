# Remove one category from a text

The removal test needs documents in which a category is certainly
absent. Instead of searching for such documents and coding them by hand,
`remove_category()` takes a document that contains the category and
deletes the article (or chapter) on it. The remaining articles and the
references to them are renumbered, so the gap does not give the deletion
away, and sentences that referred to a removed article are dropped.

## Usage

``` r
remove_category(
  text,
  heading,
  unit = c("article", "chapter"),
  mentions = c("keep", "remove"),
  mention = heading
)
```

## Arguments

- text:

  One document as a single string. Articles must start on their own
  line, e.g. "Article 12" (or "ARTICLE 12", "Art. 12"); chapters
  likewise with "Chapter 3".

- heading:

  Regular expression matched, ignoring case, against each heading line
  together with the line after it, where many documents put the title.

- unit:

  `"article"` or `"chapter"`: what to remove.

- mentions:

  `"keep"` or `"remove"` (see above).

- mention:

  Regular expression for mentions; defaults to `heading`.

## Value

A list: `text` (the edited text), `changed` (`FALSE` if no heading
matched and the text is unchanged), `removed_headings`,
`mentions_removed` (whether any mention was dropped) and `position`
(where the removed text began, in characters).

## Details

With `mentions = "remove"`, every sentence that names the category is
dropped as well. Comparing both versions separates two reasons why a
model might still report the category: "documents like this contain it"
(an expectation) and "the text names it somewhere" (a mention).

The edit is mechanical. Read
[`check_removals()`](https://lisalechner.github.io/absentia/reference/check_removals.md)
before you send edited texts to a model.

## Limits

Only article numbers written as whole numbers are renumbered ("Article
12", not "Article 12.3" or "Article XII"); in a list such as "Articles 3
and 4", only the first number is updated.

## See also

[`make_removal_test()`](https://lisalechner.github.io/absentia/reference/make_removal_test.md)
for many documents and categories at once.

## Examples

``` r
edit <- remove_category(toy_constitutions$text[1], "expression|speech")
edit$removed_headings
#> [1] "Article 3 Freedom of expression"
cat(edit$text)
#> CONSTITUTION OF THE REPUBLIC OF ARLAND
#> 
#> We, the people of Arland, give ourselves this Constitution.
#> 
#> Article 1
#> Name and territory
#> 
#> The State of Arland is a sovereign republic. Its territory is indivisible.
#> 
#> Article 2
#> Human dignity
#> 
#> Human dignity is inviolable. All persons are equal before the law.
#> 
#> Article 3
#> Elections
#> 
#> Every citizen who has reached the age of eighteen has the right to vote in free, equal and secret elections.
#> 
#> Article 4
#> Parliament
#> 
#> Legislative power is vested in Parliament. Its members serve for four years.
#> 
#> Article 5
#> Head of State
#> 
#> The President represents the State abroad and signs the laws.
#> 
#> Article 6
#> Independence of the judiciary
#> 
#> Judges are independent and subject only to the law. They may not be removed except by a court.
#> 
#> Article 7
#> Right to education
#> 
#> Everyone has the right to education. Primary schooling is free and compulsory.
#> 
#> Article 8
#> Protection of the environment
#> 
#> The State protects the natural foundations of life for present and future generations.
#> 
#> Article 9
#> Amendment of this Constitution
#> 
#> This Constitution may be amended by a two-thirds majority of Parliament. The right to vote under Article 3 may not be restricted by an amendment.
#> 
#> Article 10
#> Entry into force
#> 
#> This Constitution enters into force on the day after its publication.
```
