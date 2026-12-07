arland <- toy_constitutions$text[toy_constitutions$id == "arland"]

test_that("remove_category deletes the article, renumbers and drops references to it", {
  edit <- remove_category(arland, "\\bvot|elections?\\b")
  expect_true(edit$changed)
  expect_match(edit$removed_headings, "^Article [0-9]+ Elections$")
  expect_false(grepl("Elections", edit$text))
  numbers <- regmatches(edit$text, gregexpr("(?<=Article )[0-9]+", edit$text, perl = TRUE))[[1]]
  expect_equal(as.integer(numbers), seq_along(numbers))           # no gap in the numbering
  expect_false(grepl("right to vote under Article", edit$text))    # reference to it is gone
  expect_match(edit$text, "two-thirds majority")                   # the rest of that article stays
})

test_that("remove_category leaves a text without a matching heading alone", {
  edit <- remove_category(arland, "planets")
  expect_false(edit$changed)
  expect_identical(edit$text, arland)
})

test_that("chapters can be removed, and mentions with them", {
  text <- paste(
    "CONSTITUTION", "Chapter 1", "General provisions",
    "Article 1", "Aims. Fundamental rights apply.",
    "Chapter 2", "Fundamental rights", "Article 2", "Expression.", "Article 3", "Assembly.",
    "Chapter 3", "Final provisions", "Article 4", "See Article 3. Entry into force.",
    sep = "\n"
  )
  edit <- remove_category(text, "fundamental rights", unit = "chapter")
  expect_true(edit$changed)
  expect_false(grepl("Assembly", edit$text))
  expect_match(edit$text, "Chapter 2\nFinal provisions", fixed = TRUE)   # chapters renumbered
  expect_match(edit$text, "Article 2\nEntry into force", fixed = TRUE)   # articles renumbered
  expect_false(grepl("See Article", edit$text))
  with_mentions <- remove_category(text, "fundamental rights", unit = "chapter",
                                   mentions = "remove")
  expect_true(with_mentions$mentions_removed)
  expect_false(grepl("Fundamental rights apply", with_mentions$text))
})

test_that("make_removal_test returns texts and an answer key", {
  test <- make_removal_test(toy_constitutions[1:2, ], constitution_rights)
  key <- removal_truth(test)
  expect_true("original" %in% test$version)
  expect_true(all(test$edited[test$version != "original"]))
  expect_true(all(!key$present[key$source == "removed"]))
  expect_true(all(key$present[key$source == "heading found"]))
  expect_setequal(unique(key$source), c("removed", "heading found", "no heading"))
})

test_that("both mention versions and excerpts can be built", {
  both <- make_removal_test(toy_constitutions[1, ], constitution_rights,
                            mentions = c("keep", "remove"))
  expect_setequal(stats::na.omit(unique(both$mentions)), c("kept", "removed"))
  excerpts <- make_removal_test(toy_constitutions[1, ], constitution_rights, excerpt = 400)
  expect_true(all(nchar(excerpts$text) <= 420))
  expect_false("original" %in% excerpts$version)
  expect_true(any(grepl("excerpt", excerpts$version)))
})

test_that("check_removals shows what was removed and what is still named", {
  test <- make_removal_test(toy_constitutions[1, ], constitution_rights)
  report <- check_removals(test, toy_constitutions, constitution_rights)
  expect_equal(nrow(report), sum(test$edited))
  expect_type(report$still_mentioned, "logical")
})

test_that("the removal test explains what is wrong with its input", {
  nothing <- categories("x", "y", heading = "nothing-like-this")
  expect_warning(make_removal_test(toy_constitutions[1, ], nothing), "nothing was removed")
  expect_error(make_removal_test(toy_constitutions, constitution_rights, excerpt = 10), "excerpt")
  expect_error(make_removal_test(toy_constitutions, categories("x", "y")), "heading")
  expect_error(removal_truth(toy_constitutions), "make_removal_test")
})
