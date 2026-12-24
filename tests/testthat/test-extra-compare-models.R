three_models_run <- function() {
  common <- common_beliefs()
  models <- list(
    model_mock(constitution_rights, common, leak = 0.9, label = "Model A"),
    model_mock(constitution_rights, common, leak = 0, label = "Model B"),
    model_mock(constitution_rights, common * 0 + 0.5, leak = 0.45, label = "Model C")
  )
  test <- make_removal_test(toy_constitutions, constitution_rights)
  questions <- dplyr::bind_rows(
    questions_without_text(toy_constitutions, constitution_rights, repetitions = 1),
    questions_with_text(test, constitution_rights, "a national constitution")
  )
  answers <- ask_models(questions, models, withr::local_tempfile(.local_envir = parent.frame()),
                        quiet = TRUE)
  list(
    expectations = compare_expectations(answers, toy_constitutions_coding, constitution_rights),
    removals = test_removals(answers, removal_truth(test))
  )
}

test_that("compare_models ranks the model that reads the text first", {
  run <- three_models_run()
  comparison <- compare_models(run$expectations, run$removals)
  expect_s3_class(comparison, "absentia_comparison")
  expect_equal(comparison$model[1], "Model B")
  expect_equal(comparison$model[3], "Model A")
  expect_gt(comparison$placebo_yes_pct[comparison$model == "Model C"], 25)
  expect_output(print(comparison), "Which model to choose")
  expect_error(compare_models(run$removals, run$expectations), "compare_expectations")
})

test_that("the figures give every model the same symbol, in black and white", {
  skip_if_not_installed("ggplot2")
  run <- three_models_run()
  by_category <- list(
    plot_expectations(run$expectations),
    plot_categories(run$removals, run$expectations, min_n = 2)
  )
  symbols <- lapply(by_category, function(figure) {
    built <- ggplot2::ggplot_build(figure)
    built$plot$scales$get_scales("shape")$map(c("Model A", "Model B", "Model C"))
  })
  expect_equal(symbols[[1]], symbols[[2]])
  built <- ggplot2::ggplot_build(by_category[[1]])
  points <- which(vapply(by_category[[1]]$layers, function(l) inherits(l$geom, "GeomPoint"), logical(1)))
  colours <- built$data[[points[1]]]$colour
  expect_true(all(colours == "black"))
  expect_s3_class(plot_models(run$removals, min_n = 2), "ggplot")
  expect_error(plot_models(run$removals, min_n = 1000), "min_n")
})
