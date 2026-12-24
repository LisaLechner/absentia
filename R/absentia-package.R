#' absentia: check and correct how language models code documents
#'
#' Before you report a share, a trend or a difference between groups from documents coded by a
#' language model, check how the model errs and correct what it gets wrong. The package reports
#' false presences and false absences separately, screens models without hand coding, and corrects
#' shares and group differences with one hand-coded random sample.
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
#' * **Set up.** Describe what you want to code with [categories()], or start from
#'   [constitution_rights] or [trade_provisions]. Choose models ([model_ollama()],
#'   [model_anthropic()], [model_openai()], [model_function()]; `vignette("setup")`), check that each
#'   answers with [check_models()], and send questions with [ask_models()].
#' * **Step 1 · Screen**, without hand coding: [make_near_absence_test()] and [two_errors()] show
#'   which models report a category where a text only names it.
#' * **Step 2 · Measure** both errors on a hand-coded random sample: [two_errors()],
#'   [plot_two_errors()], and [compare_errors()] to see whether one model errs clearly less than
#'   another.
#' * **Step 3 · Correct** the shares with the same sample, within the groups you compare:
#'   [correct_with_sample()], [plot_correction()]; [correct_coding()] for the probability that each
#'   document contains a category.
#' * **Extra · Optional**: do a model's expectations leak into its reading? [make_removal_test()],
#'   [test_removals()], [compare_expectations()], [compare_models()], [plot_models()],
#'   [plot_categories()].
#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @importFrom rlang .data
## usethis namespace: end
NULL
