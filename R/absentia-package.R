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
#'    [trade_provisions]. Choose models ([model_ollama()], [model_anthropic()], [model_openai()],
#'    [model_function()]; `vignette("setup")` shows how), check that each answers with
#'    [check_models()], and send questions with [ask_models()].
#' 2. Screen the models without hand coding: [make_near_absence_test()] and [two_errors()] show
#'    which models report a category where a text only names it.
#' 3. Measure both errors on a hand-coded random sample: [two_errors()], [plot_two_errors()], and
#'    [compare_errors()] to see whether one model errs clearly less than another. Optionally, test
#'    whether expectations leak into the coding: [make_removal_test()], [test_removals()],
#'    [compare_expectations()], [compare_models()], [plot_models()], [plot_categories()].
#' 4. Code all documents with the chosen model and correct the shares with the same hand-coded
#'    sample, within the groups you compare: [correct_with_sample()]; [correct_coding()] for the
#'    probability that each document contains a category. The tests choose the model; only the
#'    hand-coded sample says how often it errs in your documents.
#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @importFrom rlang .data
## usethis namespace: end
NULL
