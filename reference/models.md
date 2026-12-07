# Choose the models to test

You decide which models to test; any mix works in one run. Each function
below describes one model: where it runs, under which name and with
which settings.
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
then sends the questions to every model you list. The settings are saved
with every answer, so you can report them and repeat the run. API keys
are read from the environment and never saved.

## Usage

``` r
model_ollama(
  name,
  num_ctx = 32768,
  think = FALSE,
  temperature = 0,
  seed = 1,
  max_tokens = 2000,
  base_url = "http://localhost:11434",
  timeout = 3600,
  label = name
)

model_anthropic(
  name = "claude-sonnet-5-5",
  effort = "low",
  max_tokens = 4000,
  api_key = Sys.getenv("ANTHROPIC_API_KEY"),
  timeout = 1800,
  label = name
)

model_openai(
  name,
  base_url = "https://api.openai.com/v1",
  api_key = Sys.getenv("OPENAI_API_KEY"),
  temperature = 0,
  seed = 1,
  max_tokens = 2000,
  max_tokens_field = "max_tokens",
  extra = list(),
  timeout = 1800,
  label = name
)

model_function(fn, label, settings = list())
```

## Arguments

- name:

  The model as the provider names it, e.g. `"gemma4:26b"` or
  `"claude-sonnet-5-5"`.

- num_ctx:

  `model_ollama()`: the context window in tokens. Ollama's default is
  small, and Ollama **cuts longer prompts without warning**; set it to
  cover the longest prompt (see
  [`estimate_cost()`](https://lisalechner.github.io/absentia/reference/estimate_cost.md)).
  [`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
  warns if it is too small.

- think:

  `model_ollama()`: `FALSE` switches off the thinking phase of reasoning
  models, which can otherwise use up `max_tokens` and leave an empty
  answer; `NULL` sends no setting, for models without a thinking phase.

- temperature:

  Sampling temperature; `NULL` sends none, for models that refuse one.

- seed:

  Random seed sent with each call, where the provider supports it;
  `NULL` sends none.

- max_tokens:

  Upper limit on the length of each answer, in tokens.

- base_url:

  Address of the server.

- timeout:

  Seconds to wait for each answer.

- label:

  The model's name in tables and figures. Defaults to `name`.

- effort:

  `model_anthropic()`: how much effort the model puts into its answer:
  `"low"`, `"medium"` or `"high"`. Low is enough for yes/no coding and
  keeps costs down.

- api_key:

  API key. Read from the environment by default; never write a key into
  a script.

- max_tokens_field:

  `model_openai()`: the name of the length setting. Newer OpenAI
  reasoning models expect `"max_completion_tokens"`.

- extra:

  `model_openai()`: further settings for the request, e.g.
  `list(reasoning_effort = "low")`. Saved with every answer.

- fn:

  `model_function()`: a function `f(system, prompt)` that returns the
  answer as text.

- settings:

  `model_function()`: a named list describing the model, saved with
  every answer.

## Value

An object of class `absentia_model`.

## Details

The models themselves are not part of the package.
[`vignette("setup")`](https://lisalechner.github.io/absentia/articles/setup.md)
shows how to install a model on your own computer or get an API key, and
[`check_models()`](https://lisalechner.github.io/absentia/reference/check_models.md)
whether each model answers.

- `model_ollama()`: a model on your own computer, served by
  [Ollama](https://ollama.com). Nothing leaves the computer, which makes
  this the choice for confidential documents.

- `model_anthropic()`: Claude, through Anthropic's API (key in
  `ANTHROPIC_API_KEY`).

- `model_openai()`: any service that offers the OpenAI interface: OpenAI
  itself, Google Gemini
  (`https://generativelanguage.googleapis.com/v1beta/openai`), Mistral
  (`https://api.mistral.ai/v1`), OpenRouter
  (`https://openrouter.ai/api/v1`, many models behind one key),
  Together, Groq, or a vLLM or LM Studio server.

- `model_function()`: anything else, through an R function
  `f(system, prompt)` that returns the answer as text, e.g. a wrapper
  around an 'ellmer' chat or your institute's server.

- [`model_mock()`](https://lisalechner.github.io/absentia/reference/model_mock.md):
  a simulated model with known expectations, for trying the package
  offline.

## See also

[`check_models()`](https://lisalechner.github.io/absentia/reference/check_models.md)
to see whether each model answers,
[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)
to send the questions.

## Examples

``` r
model_ollama("gemma4:26b", num_ctx = 65536, label = "Gemma 4 26B")
#> <absentia_model> Gemma 4 26B 
#>   provider: ollama
#>   model: gemma4:26b
#>   num_ctx: 65536
#>   think: FALSE
#>   temperature: 0
#>   seed: 1
#>   max_tokens: 2000
#>   base_url: http://localhost:11434
if (FALSE) { # \dontrun{
models <- list(
  model_ollama("gemma4:26b", num_ctx = 65536, label = "Gemma 4 26B"),
  model_anthropic("claude-sonnet-5-5", label = "Claude Sonnet 5.5"),
  model_openai("gpt-6-luna", temperature = NULL, max_tokens_field = "max_completion_tokens",
               label = "GPT-6 Luna"),
  model_openai("gemini-3-flash", label = "Gemini 3 Flash",
               base_url = "https://generativelanguage.googleapis.com/v1beta/openai",
               api_key = Sys.getenv("GEMINI_API_KEY"))
)
} # }
```
