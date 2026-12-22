## Submission

This is a new submission.

## Test environments

* local: macOS (R release); Ubuntu 24.04 (R release), `R CMD check --as-cran`
* GitHub Actions: macOS, Windows and Ubuntu (R devel, release and oldrel-1)
* win-builder: R devel

## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new submission.
* Possibly misspelled words in DESCRIPTION: "Rogan" and "Gladen" are the authors of the cited
  method (Rogan and Gladen 1978, <doi:10.1093/oxfordjournals.aje.a112510>), not misspellings.

## Notes for the reviewer

* All examples, tests and vignettes run offline. They use the simulated model `model_mock()` and
  the invented constitutions shipped with the package; no API key, model server or internet
  connection is needed.
* Functions that call external services (`model_ollama()`, `model_anthropic()`, `model_openai()`)
  are only used in `\dontrun{}` examples, because they need a local server or a paid API key.
* Answer files are written only where the user says (`file` argument of `ask_models()`); examples,
  tests and vignettes write to `tempfile()`.
