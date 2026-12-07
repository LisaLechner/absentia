# Setting up the models you want to test

absentia does not come with language models. It sends questions to
models you can already reach, and compares their answers. Before a test
you need at least one model, and for a comparison two or more. There are
two ways to reach a model:

- **On your own computer**, with [Ollama](https://ollama.com). Free, and
  nothing leaves your computer: the choice for confidential documents.
- **Through a provider’s API**, such as Anthropic, OpenAI, Google or
  Mistral. Nothing to install, but you need an account and an API key,
  you pay per use, and your texts are sent to the provider.

To try the package without either, use the simulated model
[`model_mock()`](https://lisalechner.github.io/absentia/reference/model_mock.md),
as in
[`vignette("absentia")`](https://lisalechner.github.io/absentia/articles/absentia.md).

## A model on your own computer: Ollama

1.  Download Ollama from <https://ollama.com>, install it and open it.
    It runs in the background and waits for questions.

2.  Download a model. In the Terminal (macOS, Linux) or the command
    prompt (Windows), type, for example:

        ollama pull gemma4:26b

    Ollama’s website lists all models and their sizes. A model needs
    about as much memory as its download size, plus room for the text.
    Large models need a large computer; if a model is slow or does not
    load, choose a smaller one.

3.  Check what is installed with `ollama list`. Use the name in the
    first column in R:

``` r

library(absentia)
gemma <- model_ollama("gemma4:26b", label = "Gemma 4 26B")
```

## A model through an API: Anthropic

1.  Create an account at <https://platform.claude.com> and add credit
    under Billing. You pay per use;
    [`estimate_cost()`](https://lisalechner.github.io/absentia/reference/estimate_cost.md)
    shows the number of calls and tokens before you start.

2.  Under Settings, API keys, click Create key. The key starts with
    `sk-ant-` and is shown only once, so copy it right away.

3.  Save the key where R finds it at every start, and nowhere else (not
    in a script, not in a shared folder, not in git). Open the file with

    ``` r

    usethis::edit_r_environ()
    ```

    add one line, save the file and restart R:

        ANTHROPIC_API_KEY=sk-ant-...

4.  Check that R sees the key, without printing it:

``` r

nzchar(Sys.getenv("ANTHROPIC_API_KEY"))   # TRUE
sonnet <- model_anthropic("claude-sonnet-5-5", label = "Claude Sonnet 5.5")
```

R reads only one `.Renviron` file: the one in your project folder if
there is one, otherwise the one in your home folder. If R does not find
the key inside a project, that is usually why.

## Other providers

Most other providers offer the same interface as OpenAI, so
[`model_openai()`](https://lisalechner.github.io/absentia/reference/models.md)
reaches them with the right address and key. Create a key on the
provider’s website and save it in `.Renviron` as above, under a name of
your choice:

| Provider | `base_url` | Line in `.Renviron` |
|----|----|----|
| OpenAI | `https://api.openai.com/v1` (the default) | `OPENAI_API_KEY=...` |
| Google Gemini | `https://generativelanguage.googleapis.com/v1beta/openai` | `GEMINI_API_KEY=...` |
| Mistral | `https://api.mistral.ai/v1` | `MISTRAL_API_KEY=...` |
| OpenRouter, many models behind one key | `https://openrouter.ai/api/v1` | `OPENROUTER_API_KEY=...` |
| A server at your university (vLLM, LM Studio) | the server’s address, ending in `/v1` | as your IT department says |

``` r

mistral <- model_openai(
  "mistral-large-latest", label = "Mistral Large",
  base_url = "https://api.mistral.ai/v1", api_key = Sys.getenv("MISTRAL_API_KEY")
)
```

For anything else,
[`model_function()`](https://lisalechner.github.io/absentia/reference/models.md)
turns any R function that returns an answer as text into a model, for
example a chat from the ‘ellmer’ package.

## Check that every model answers

``` r

models <- list(gemma, sonnet, mistral)
check_models(models)
#> ✔ Gemma 4 26B answers (2.1 s).
#> ✔ Claude Sonnet 5.5 answers (1.4 s).
#> ✖ Mistral Large: HTTP 401 Unauthorized. Invalid API key
```

Each problem comes with the reason. The most common:

- *No API key*: the key is not in `.Renviron`, or R was not restarted
  after saving it.
- *Ollama does not answer*: the Ollama app is not open.
- *Ollama has no model called …*: download it with `ollama pull`, or use
  the name shown by `ollama list`.
- *HTTP 401*: the key is wrong or was deleted.
- *Credit balance too low*, or *HTTP 429*: add credit, or make fewer
  calls at once (lower `workers` in
  [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)).

When every model answers, continue with
[`vignette("own-models")`](https://lisalechner.github.io/absentia/articles/own-models.md).
