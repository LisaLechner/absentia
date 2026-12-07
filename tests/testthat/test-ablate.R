test_that("ablate removes the article, renumbers, and drops references to it", {
  a <- ablate(toy_agreements$text[1], "safeguard")
  expect_true(a$ok)
  expect_false(grepl("safeguard", a$text, ignore.case = TRUE))
  heads <- as.integer(regmatches(a$text, gregexpr("(?<=Article )[0-9]+", a$text, perl = TRUE))[[1]])
  expect_equal(heads, seq_along(heads))                 # no gap in the numbering
  expect_false(grepl("including Article 3", a$text))    # the reference to the removed article is gone
})

test_that("ablate leaves texts without a match alone", {
  a <- ablate(toy_agreements$text[1], "procurement")
  expect_false(a$ok)
  expect_identical(a$text, toy_agreements$text[1])
})

test_that("ablate_docs returns edited versions and the known truth", {
  ab <- ablate_docs(toy_agreements[1:2, ], desta_core)
  tr <- ablation_truth(ab)
  expect_true(all(c("original") %in% ab$version))
  expect_true(all(!tr$present[startsWith(tr$version, "without")]))
  ex <- ablate_docs(toy_agreements[3, ], desta_core, excerpt = 400)
  expect_true(all(nchar(ex$text) <= 420))
  expect_true(any(startsWith(ex$version, "with ")))
})

test_that("chapters can be removed, and mentions with them", {
  txt <- paste("AGREEMENT", "Chapter 1", "General provisions", "Article 1", "Aims. Trade remedies apply.",
               "Chapter 2", "Trade remedies", "Article 2", "Safeguards.", "Article 3", "Anti-dumping.",
               "Chapter 3", "Final provisions", "Article 4", "See Article 3. Entry into force.", sep = "\n")
  a <- ablate(txt, "trade remedies", unit = "chapter")
  expect_true(a$ok)
  expect_false(grepl("Safeguards", a$text))
  expect_match(a$text, "Chapter 2\nFinal provisions")      # chapters renumbered
  expect_match(a$text, "Article 2\nEntry into force", fixed = FALSE)
  expect_false(grepl("See Article", a$text))                # reference to a removed article dropped
  b <- ablate(txt, "trade remedies", unit = "chapter", mentions = "remove")
  expect_false(grepl("Trade remedies apply", b$text))
})

test_that("both mention versions and excerpts are built, with warnings for no match", {
  ab <- ablate_docs(toy_agreements[1, ], desta_core, mentions = c("keep", "remove"))
  expect_true(any(grepl("mentions remove", ab$version)))
  expect_warning(ablate_docs(toy_agreements[1, ], provisions("x", "y", pattern = "nothing-like-this")), "No pattern")
  expect_error(ablate_docs(toy_agreements, desta_core, excerpt = 10), "excerpt")
  expect_error(ablate_docs(toy_agreements, provisions("x", "y")), "pattern")
  expect_output(print(desta_core), "provisions")
})
