# Beliefs most people hold about constitutions, for the simulated model.
common_beliefs <- function() {
  c(free_expression = 0.9, judicial_independence = 0.85, right_to_vote = 0.85,
    right_to_education = 0.7, free_press = 0.65, environment = 0.5, death_penalty_ban = 0.4,
    space_travel = 0.01)
}

# A full run on the invented constitutions with one simulated model.
toy_run <- function(leak = 0.8, repetitions = 1) {
  model <- model_mock(constitution_rights, common_beliefs(), leak = leak, label = "simulated")
  test <- make_removal_test(toy_constitutions, constitution_rights)
  questions <- dplyr::bind_rows(
    questions_without_text(toy_constitutions, constitution_rights, repetitions = repetitions),
    questions_with_text(test, constitution_rights, "a national constitution")
  )
  file <- withr::local_tempfile(fileext = ".jsonl", .local_envir = parent.frame())
  answers <- ask_models(questions, model, file, quiet = TRUE)
  list(answers = answers, test = test, questions = questions, file = file, model = model)
}

# A reply from a model server, as httr2 would return it.
fake_reply <- function(body) {
  function(req) httr2::response_json(body = body)
}
