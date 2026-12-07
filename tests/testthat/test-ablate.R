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
  expect_false(a$ok); expect_identical(a$text, toy_agreements$text[1])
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
