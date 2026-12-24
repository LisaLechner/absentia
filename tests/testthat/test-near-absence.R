test_that("near-absences are planted only where a category is not mentioned", {
  test <- make_near_absence_test(toy_constitutions, constitution_rights, kind = c("importance", "later"))
  key <- near_absence_truth(test)
  expect_true(nrow(test) > 0)
  expect_true(all(!key$present))
  expect_true(all(key$source == "planted"))
  expect_setequal(unique(key$mentions), c("importance", "later"))
  # the planted category was not mentioned in the original document
  for (i in seq_len(min(10, nrow(key)))) {
    original <- toy_constitutions$text[toy_constitutions$id == key$doc[i]]
    pattern <- constitution_rights$mention[constitution_rights$name == key$category[i]]
    expect_false(grepl(pattern, original, ignore.case = TRUE, perl = TRUE))
  }
  # one new article per edited text
  expect_true(all(grepl(" bis\n", test$text)))
})

test_that("two_errors gives both errors, discrimination and threshold with intervals", {
  beliefs <- c(free_expression = 0.9, free_press = 0.5)
  lean <- model_mock(constitution_rights, beliefs, leak = 0.6, label = "leans")
  answers <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                        lean, tempfile(), quiet = TRUE)
  out <- two_errors(answers, toy_constitutions_coding, draws = 100)
  expect_equal(nrow(out), 1)
  expect_true(all(c("false_presence_pct", "false_absence_pct", "discrimination", "threshold",
                    "threshold_low", "threshold_high") %in% names(out)))
  expect_true(out$false_presence_pct_low <= out$false_presence_pct)
  by_cat <- two_errors(answers, toy_constitutions_coding, by = "category", draws = 100)
  expect_true(nrow(by_cat) > 1)
})

test_that("plot_two_errors draws per model and per category", {
  skip_if_not_installed("ggplot2")
  beliefs <- c(free_expression = 0.9, free_press = 0.5)
  models <- list(model_mock(constitution_rights, beliefs, leak = 0.6, label = "A"),
                 model_mock(constitution_rights, beliefs, leak = 0.05, label = "B"))
  answers <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                        models, tempfile(), quiet = TRUE)
  p1 <- plot_two_errors(two_errors(answers, toy_constitutions_coding, draws = 60))
  p2 <- plot_two_errors(two_errors(answers, toy_constitutions_coding, by = "category", draws = 60))
  expect_s3_class(p1, "ggplot")
  expect_s3_class(p2, "ggplot")
  expect_error(plot_two_errors(data.frame(x = 1)))
})

test_that("the mock is fooled by planted near-absences only as often as asked", {
  test <- make_near_absence_test(toy_constitutions, constitution_rights, kind = "later")
  questions <- questions_with_text(test, constitution_rights, "a constitution")
  never <- model_mock(constitution_rights, c(free_press = 0.5), leak = 0, fooled = 0, label = "never")
  always <- model_mock(constitution_rights, c(free_press = 0.5), leak = 0, fooled = 1, label = "always")
  answers <- ask_models(questions, list(never, always), tempfile(), quiet = TRUE)
  out <- two_errors(answers, near_absence_truth(test), draws = 50)
  expect_equal(out$false_presence_pct[out$model == "never"], 0)
  expect_equal(out$false_presence_pct[out$model == "always"], 100)
  expect_error(model_mock(constitution_rights, c(free_press = 0.5), fooled = 2))
})

test_that("the functions leave the random seed of the session unchanged", {
  set.seed(42); before <- .Random.seed
  test <- make_near_absence_test(toy_constitutions[1:3, ], constitution_rights)
  expect_identical(.Random.seed, before)
})

test_that("documents without articles get the passage as a paragraph of their own", {
  manifesto <- paste(c("We stand for a fair economy.", "We will build schools.", "We will cut taxes for families.",
                       "We will protect the environment.", "We will reform pensions."), collapse = "\n\n")
  docs <- data.frame(id = "m1", text = manifesto)
  cats <- categories(c("health", "defence"), c("public health care", "the armed forces"),
                     heading = c("health", "defence"), mention = c("health", "defen[cs]e|armed forces"))
  test <- make_near_absence_test(docs, cats)
  expect_equal(nrow(test), 2)
  edited <- strsplit(test$text[1], "\n\n", fixed = TRUE)[[1]]
  expect_length(edited, 6)
  expect_true(any(grepl("The importance of", edited)))
  expect_false(grepl("The importance of", edited[1]) || grepl("The importance of", edited[6]))
})
