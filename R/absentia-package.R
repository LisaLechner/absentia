#' absentia: false positives and false negatives in language model coding
#'
#' Tools to check how large language models err when they code whether documents contain a
#' category, such as a provision in a treaty, a right in a constitution or a pledge in a party
#' manifesto. The package reports false positives and false negatives separately, tests for false
#' positives without hand coding, and corrects estimated shares for the errors that remain.
#'
#' A language model that codes whether a text contains a category can err in two ways: it can
#' report a category that the text lacks (a false presence) or miss one that the text contains (a
#' false absence). One agreement score, such as accuracy, kappa or F1, pools the two and hides
#' which way the bias goes. The two errors also come from different features of a text: false
#' presences from passages that name a category without containing it (near-absences, such as
#' exceptions or promises to negotiate later), false absences from short obligations buried in
#' articles on other matters. absentia measures them separately and tests for each where it
#' arises.
#'
#' @section Words used in this package:
#' * **Category**: anything a document may or may not contain and that you want to code, such as a
#'   right, a provision or a policy pledge. Defined with [categories()].
#' * **False presence** (a false positive): the model says a category is there, but the text
#'   lacks it. **False absence** (a false negative): the model says it is absent, but the text
#'   contains it.
#' * **Discrimination** and **threshold**: from signal detection theory. Discrimination says how
#'   well a model tells present from absent; the threshold says which way it leans. A change of
#'   the prompt that trades one error for the other moves the threshold, not discrimination.
#' * **Near-absence**: a passage that names a category without containing it. Planted by
#'   [make_near_absence_test()], it gives a test of false presences that needs no hand coding.
#' * **Removal test**: documents from which the article on one category has been deleted, so the
#'   category is absent by construction.
#' * **Expectation**: how likely a model thinks a category is in a document, judged from a short
#'   description without the text. Where expectations leak into the coding, false presences are
#'   most frequent where the category is common.
#'
#' @section Workflow:
#' 1. Describe what you want to code: [categories()], or start from [constitution_rights] or
#'    [trade_provisions].
#' 2. Choose models ([model_ollama()], [model_anthropic()], [model_openai()],
#'    [model_function()]; `vignette("setup")` shows how), check that each answers with
#'    [check_models()], and send questions with [ask_models()].
#' 3. Measure both errors: [two_errors()] and [plot_two_errors()], against a hand-coded sample
#'    (both errors) or a near-absence test (false presences, no hand coding).
#' 4. Test where errors come from: [make_removal_test()], [test_removals()] and
#'    [compare_expectations()]; choose with [compare_models()], [plot_models()] and
#'    [plot_categories()].
#' 5. Correct: after coding all documents with the chosen model, [correct_with_sample()]
#'    corrects the shares with a hand-coded random sample; [correct_shares()] and
#'    [correct_coding()] correct them with the error rates of a removal test.
#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @importFrom rlang .data
## usethis namespace: end
NULL
