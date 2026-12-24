test_that("correct_coding gives the share present among sampled documents with the same answer", {
  set.seed(4)
  truth <- rbinom(400, 1, 0.3) == 1
  says <- ifelse(truth, rbinom(400, 1, 0.85), rbinom(400, 1, 0.2))
  coding <- data.frame(model = "m", doc = paste0("d", 1:400), condition = "with_text", category = "c",
                       claims_present = says)
  hand <- data.frame(doc = coding$doc[1:100], category = "c", present = truth[1:100])
  out <- correct_coding(coding, hand)
  expect_named(out, c("model", "doc", "category", "claims_present", "prob_present", "hand_coded"))
  expect_equal(nrow(out), 400)
  out <- out[match(coding$doc, out$doc), ]                       # back to the order of the documents
  expect_true(all(out$hand_coded[1:100]) && !any(out$hand_coded[101:400]))
  expect_equal(out$prob_present[1:100], as.numeric(truth[1:100]))
  yes <- says[1:100] == 1
  expected_yes <- (sum(truth[1:100][yes]) + 0.5) / (sum(yes) + 1)
  expect_equal(unique(out$prob_present[101:400][says[101:400] == 1]), expected_yes)
})

test_that("corrections refuse edited test copies and odd input", {
  run <- toy_run(leak = 0.4)
  expect_error(correct_coding(run$answers, toy_constitutions_coding), "several versions")
  expect_error(correct_with_sample(run$answers, toy_constitutions_coding), "several versions")
  originals <- run$answers[run$answers$version %in% c(NA, "original"), ]
  expect_error(correct_coding(originals, data.frame(doc = "x", category = "y", present = TRUE)), "No document")
  expect_error(correct_with_sample(originals, toy_constitutions_coding, level = 2), "between 0 and 1")
  expect_error(correct_with_sample(originals, data.frame(doc = "a", category = "b", present = "maybe")), "TRUE")
})
