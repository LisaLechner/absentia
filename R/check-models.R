#' Does each model answer?
#'
#' Sends each model one short question and reports whether it answered, how long it took and, if
#' not, why: a missing API key, a model that is not installed, a server that is not running. Run
#' it once after setting up your models (see `vignette("setup")`), before you build the
#' questions. A failed check costs nothing; [ask_models()] would stop at the same problem.
#'
#' @param models A model (see [models]) or a list of models.
#' @return A tibble with one row per model, invisibly: `model`, `answers` (`TRUE` or `FALSE`),
#'   `seconds` and `problem` (`NA` if the model answered).
#' @seealso [models] to describe the models, `vignette("setup")` to install them.
#' @examples
#' check_models(model_mock(constitution_rights, c(free_expression = 0.95), label = "Mock"))
#' @export
check_models <- function(models) {
  models <- as_model_list(models)
  checks <- lapply(models, function(model) {
    started <- Sys.time()
    reply <- call_model(
      model, "You are a careful research assistant.", "Reply with the single word: ready."
    )
    text <- reply$text %||% ""
    problem <- if (is_error(text)) {
      error_text(text)
    } else if (!nzchar(trimws(text))) {
      "The answer was empty."
    } else {
      NA_character_
    }
    tibble::tibble(
      model = model$label,
      answers = is.na(problem),
      seconds = round(as.numeric(difftime(Sys.time(), started, units = "secs")), 1),
      problem = problem
    )
  })
  checks <- dplyr::bind_rows(checks)

  for (row in seq_len(nrow(checks))) {
    check <- checks[row, ]
    if (check$answers) {
      cli::cli_bullets(c(v = "{check$model} answers ({check$seconds} s)."))
    } else {
      cli::cli_bullets(problem_bullets(check$model, check$problem))
    }
  }
  invisible(checks)
}
