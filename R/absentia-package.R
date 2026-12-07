#' absentia: check what a language model assumes before it codes your texts
#'
#' When we code texts with a language model, we rarely ask what the model already believes about
#' documents of this kind. Models trained on many constitutions "know" that nearly all guarantee
#' freedom of expression, and may report that guarantee in a constitution that lacks it. absentia
#' tests for this before your main coding run, so you can choose models on evidence and leave out
#' those whose expectations leak into their coding.
#'
#' @section Words used in this package:
#' * **Category**: anything a document may or may not contain and that you want to code, such as a
#'   right, a provision or a policy pledge. Defined with [categories()].
#' * **Expectation**: how likely a model thinks a category is in a document, judged from a short
#'   description of the document, without its text. When expectations rather than the text decide
#'   a model's answer, the model presumes what documents of this kind usually contain.
#' * **Removal test**: documents in which the article on one category has been deleted, so the
#'   category is absent by construction and no hand coding is needed.
#' * **False presence**: the model says a category is there, but the text lacks it.
#'   **False absence**: the model says a category is absent, but the text contains it.
#' * **Leak**: false presences are more frequent where the model expected the category. A model
#'   whose expectations leak says absent categories are there, most often where they are common.
#'
#' @section Workflow:
#' 1. Describe what you want to code: [categories()], or start from [constitution_rights].
#' 2. Build the questions: [questions_without_text()] for the expectations;
#'    [make_removal_test()] and [questions_with_text()] for the removal test. Check the edits
#'    with [check_removals()] and the size of the run with [estimate_cost()].
#' 3. Choose models ([model_ollama()], [model_anthropic()], [model_openai()],
#'    [model_function()]; `vignette("setup")` shows how to set them up), check that each answers
#'    with [check_models()], and send the questions with [ask_models()].
#' 4. Compare: [test_removals()] counts each model's wrong answers, shown per category by
#'    [plot_categories()] and per model by [plot_models()]; [compare_models()] gives the table.
#' 5. Explain: [compare_expectations()] and [plot_expectations()] show what each model expects,
#'    which is where its wrong answers come from.
#' 6. Correct: after coding all your documents with the chosen model, [correct_shares()] and
#'    [correct_coding()] correct its coding with the error rates from the test.
#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @importFrom rlang .data
## usethis namespace: end
NULL
