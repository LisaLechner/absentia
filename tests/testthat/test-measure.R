test_that("profile and disguise test find a known leak", {
  r <- toy_run(leak = 0.8)
  prof <- presumption_profile(r$ans, desta_core_shares, desta_core)
  expect_s3_class(prof, "absentia_profile")
  expect_lt(abs(prof$by_model$bias), 15)
  expect_gt(prof$by_model$ranking, 0.5)
  dt <- disguise_test(r$ans, ablation_truth(r$ab))
  expect_s3_class(dt, "absentia_disguise")
  expect_gt(dt$rates$false_presence, 20)
  expect_lt(dt$rates$false_absence, 15)
  expect_output(print(prof), "bias")
  expect_output(print(dt), "false_presence")
})

test_that("a careful model shows no leak", {
  r <- toy_run(leak = 0)
  dt <- disguise_test(r$ans, ablation_truth(r$ab))
  expect_equal(dt$rates$false_presence, 0)
})

test_that("coded truth (no deletion) works too", {
  r <- toy_run()
  coded <- ablation_truth(r$ab)
  coded <- coded[coded$version == "original", c("doc", "provision", "present")]
  dt <- disguise_test(r$ans[is.na(r$ans$version) | r$ans$version == "original", ], coded)
  expect_true(nrow(dt$rates) == 1)
  expect_error(disguise_test(r$ans, data.frame(doc = "zz", provision = "x", present = TRUE)), "match")
})

test_that("plots are ggplot objects with one shared scale", {
  skip_if_not_installed("ggplot2")
  r <- toy_run()
  p <- plot_presumptions(presumption_profile(r$ans, desta_core_shares, desta_core))
  expect_s3_class(p, "ggplot")
  p2 <- plot_disguise(disguise_test(r$ans, ablation_truth(r$ab)), min_n = 1)
  expect_s3_class(p2, "ggplot")
  expect_false(isTRUE(p2$facet$params$free$x))
})
