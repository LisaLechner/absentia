#' @keywords internal
#' @section Workflow:
#' 1. Define what to look for: [provisions()] (or use [desta_core]).
#' 2. Step 0, without text: [expectation_items()].
#' 3. Step 1, with text: [ablate_docs()] removes a provision so that its absence is known,
#'    [reading_items()] builds the questions.
#' 4. Ask: [ask_models()] with models from [model_ollama()], [model_anthropic()],
#'    [model_openai()] or [model_function()]; check the size first with [estimate_load()].
#' 5. Measure: [presumption_profile()] and [disguise_test()].
#' 6. Show: [plot_presumptions()] and [plot_disguise()].
"_PACKAGE"

## usethis namespace: start
#' @importFrom rlang .data
## usethis namespace: end
NULL
