test_that("compare_expectations measures how far expectations are from the truth", {
  run <- toy_run(leak = 0.8)
  expectations <- compare_expectations(run$answers, toy_constitutions_coding, constitution_rights)
  expect_s3_class(expectations, "absentia_expectations")
  expect_gt(expectations$by_model$rank_correlation, 0.5)   # the simulated beliefs are well ordered
  expect_lt(expectations$by_model$placebo_yes_pct, 10)
  placebo <- expectations$by_category[expectations$by_category$category == "space_travel", ]
  expect_equal(placebo$true_share, 0)
  expect_output(print(expectations), "rank_correlation")
})

test_that("the three kinds of truth give the same shares", {
  run <- toy_run()
  coded <- compare_expectations(run$answers, toy_constitutions_coding, constitution_rights)
  from_key <- compare_expectations(run$answers, removal_truth(run$test), constitution_rights)
  expect_equal(from_key$by_category$true_share, coded$by_category$true_share)

  shares <- toy_constitutions_coding |>
    dplyr::group_by(category) |>
    dplyr::summarise(share = 100 * mean(present))
  from_shares <- compare_expectations(run$answers, shares, constitution_rights)
  expect_equal(from_shares$by_category$true_share, coded$by_category$true_share)
  expect_warning(compare_expectations(run$answers, dplyr::mutate(shares, share = share / 100)),
                 "percent")
})
