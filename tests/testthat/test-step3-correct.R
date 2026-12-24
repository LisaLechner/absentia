test_that("correct_with_sample recovers the true share when every document is in the sample", {
  mock <- model_mock(constitution_rights, c(free_expression = 0.9, free_press = 0.5), leak = 0.7, label = "M")
  coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                       mock, tempfile(fileext = ".jsonl"), quiet = TRUE)
  truth <- tapply(toy_constitutions_coding$present, toy_constitutions_coding$category, mean)
  for (split in c("none", "answer")) {
    out <- correct_with_sample(coding, toy_constitutions_coding, split = split)
    expect_equal(out$corrected_pct, as.vector(100 * truth[out$category]))
    expect_true(all(out$corrected_low == out$corrected_high))  # no sampling error left
  }
})

test_that("correct_with_sample gives intervals for a sample and checks its input", {
  mock <- model_mock(constitution_rights, c(free_expression = 0.9), leak = 0.1, label = "M")
  coding <- ask_models(questions_with_text(toy_constitutions, constitution_rights, "a constitution"),
                       mock, tempfile(fileext = ".jsonl"), quiet = TRUE)
  hand <- toy_constitutions_coding[toy_constitutions_coding$doc %in% toy_constitutions$id[1:10], ]
  out <- correct_with_sample(coding, hand)
  expect_true(all(out$n_sample == 10))
  expect_true(all(out$corrected_low <= out$corrected_pct & out$corrected_pct <= out$corrected_high))
  expect_error(correct_with_sample(coding, data.frame(doc = "x", category = "y", present = TRUE)))
  expect_error(correct_with_sample(coding, hand, level = 2))
})

test_that("a sample without any disagreement still gives an interval wider than zero", {
  docs <- paste0("d", 1:200)
  coding <- data.frame(model = "m", doc = docs, condition = "with_text", category = "c",
                       claims_present = rep(c(1, 0), c(8, 192)))
  hand <- data.frame(doc = docs[c(1, 50:98)], category = "c", present = c(TRUE, rep(FALSE, 49)))
  out <- correct_with_sample(coding, hand, split = "none")
  expect_equal(out$n_disagree, 0)
  expect_gt(diff(unlist(correct_with_sample(coding, hand)[c("corrected_low", "corrected_high")])), 2)
  expect_gt(out$corrected_high - out$corrected_low, 2)          # the 0.2.0 interval had width 0 here
  expect_true(out$sample_low <= out$sample_pct && out$sample_pct <= out$sample_high)
  # the Agresti-Coull floor: (0 + z^2/2) / (50 + z^2), times the finite-population correction
  z <- qnorm(0.975); p <- (z^2 / 2) / (50 + z^2)
  se <- sqrt(p * (1 - p) / (50 + z^2)) * sqrt(150 / 199)
  expect_equal(out$corrected_se, 100 * se)
})

test_that("post-stratification on the answer weights the share present within each answer", {
  docs <- paste0("d", 1:100)
  says <- rep(c(1, 0), c(40, 60))
  coding <- data.frame(model = "m", doc = docs, condition = "with_text", category = "c", claims_present = says)
  # sample: 10 called present (6 really present), 10 called absent (1 really present)
  hand <- data.frame(doc = docs[c(1:10, 41:50)], category = "c", present = c(rep(c(TRUE, FALSE), c(6, 4)), rep(c(TRUE, FALSE), c(1, 9))))
  out <- correct_with_sample(coding, hand, split = "answer")
  expect_equal(out$corrected_pct, 100 * (0.4 * 0.6 + 0.6 * 0.1))
  expect_equal(out$method, "post-stratified on the answer")
  # without any sampled document the model calls present, it falls back to the difference estimator
  out2 <- correct_with_sample(coding, hand[11:20, ], split = "answer")
  expect_equal(out2$method, "difference")
})

test_that("by corrects within groups and gives their difference", {
  set.seed(5)
  docs <- paste0("d", 1:300)
  group <- rep(c("early", "late"), each = 150)
  truth <- rbinom(300, 1, ifelse(group == "early", 0.2, 0.2)) == 1
  says <- ifelse(truth, 1, rbinom(300, 1, ifelse(group == "early", 0.05, 0.4)))   # errors differ by group
  coding <- data.frame(model = "m", doc = docs, condition = "with_text", category = "c", claims_present = says)
  hand <- data.frame(doc = docs, category = "c", present = truth)      # everything hand-coded: exact
  out <- correct_with_sample(coding, hand, by = data.frame(doc = docs, group = group))
  expect_equal(out$group, c("early", "late", "late minus early"))
  expect_equal(out$corrected_pct[3], out$corrected_pct[2] - out$corrected_pct[1])
  expect_equal(out$corrected_pct[3], 100 * (mean(truth[group == "late"]) - mean(truth[group == "early"])))
  expect_gt(out$model_pct[3], 10)                                      # the model alone shows a false trend
})

test_that("the point estimate is not cut at zero, only its interval", {
  docs <- paste0("d", 1:100)
  coding <- data.frame(model = "m", doc = docs, condition = "with_text", category = "c",
                       claims_present = rep(c(1, 0), c(1, 99)))
  hand <- data.frame(doc = docs[1:20], category = "c", present = FALSE)
  out <- correct_with_sample(coding, hand, split = "none")
  expect_lt(out$corrected_pct, 0)
  expect_gte(out$corrected_low, 0)
})

test_that("compare_errors marks an interval of width zero as undecided", {
  ans <- data.frame(model = rep(c("a", "b"), each = 20), doc = rep(paste0("d", 1:10), 4),
                    condition = "with_text", category = rep(rep(c("x", "y"), each = 10), 2), claims_present = 0)
  truth <- data.frame(doc = rep(paste0("d", 1:10), 2), category = rep(c("x", "y"), each = 10), present = FALSE)
  out <- suppressMessages(compare_errors(ans, truth, draws = 50))
  expect_true(all(is.na(out$excludes_zero[out$difference_high - out$difference_low <= 0])))
})

test_that("plot_correction draws shares and differences of one model", {
  skip_if_not_installed("ggplot2")
  docs <- paste0("d", 1:40)
  coding <- data.frame(model = "m", doc = docs, condition = "with_text", category = "c",
                       claims_present = rep(c(1, 0), 20))
  hand <- data.frame(doc = docs[1:20], category = "c", present = rep(c(TRUE, FALSE, FALSE, FALSE), 5))
  groups <- data.frame(doc = docs, group = rep(c("early", "late"), each = 20))
  out <- correct_with_sample(coding, rbind(hand, data.frame(doc = docs[21:30], category = "c", present = FALSE)), by = groups)
  expect_s3_class(plot_correction(out), "ggplot")
  expect_s3_class(plot_correction(out, show = "difference"), "ggplot")
  expect_error(plot_correction(correct_with_sample(coding, hand), show = "difference"))
  expect_error(plot_correction(rbind(out, transform(out, model = "n"))))
})
