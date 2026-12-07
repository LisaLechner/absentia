# Models to ask

Each function returns a model: a label and a function that sends one
system prompt and one question and returns the answer text with what the
call did (why it stopped, tokens). The settings are stored with every
answer, so a run can be described and repeated. API keys are read from
the environment and never stored.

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

model_mock(provisions, priors, leak = 0.5, seed = 1, label = "mock")
```

## Arguments

- name:

  The model as the server knows it, e.g. `"gemma4:26b"` or
  `"claude-sonnet-5-5"`.

- num_ctx:

  `model_ollama()`: context window in tokens. Ollama's default is small
  and **silently cuts** longer prompts; set it to cover the longest
  prompt (see
  [`estimate_load()`](https://lisalechner.github.io/absentia/reference/estimate_load.md)).

- think:

  `model_ollama()`: `FALSE` switches off the thinking phase of reasoning
  models (otherwise thinking can use up `max_tokens` and leave an empty
  answer); `NULL` sends nothing, for models without a thinking phase.

- temperature:

  Sampling temperature; `NULL` sends none (for models that refuse one).

- seed:

  Random seed sent with each call where the server supports it (`NULL`:
  none).

- max_tokens:

  Upper limit on answer tokens.

- base_url:

  Server address.

- timeout:

  Seconds per call.

- label:

  The model's name in tables and figures. Defaults to `name`.

- effort:

  `model_anthropic()`: output effort, `"low"`, `"medium"` or `"high"`.

- api_key:

  API key. Read from the environment by default; never write a key into
  a script.

- max_tokens_field:

  `model_openai()`: name of the length field. Newer OpenAI reasoning
  models want `"max_completion_tokens"`.

- extra:

  `model_openai()`: further fields for the request body, e.g.
  `list(reasoning_effort = "low")`. Stored with every answer.

- fn:

  `model_function()`: a function `f(system, prompt)` returning the
  answer as a string.

- settings:

  `model_function()`: a named list describing the model, stored with
  every answer.

- provisions:

  `model_mock()`: the provisions; their `pattern`s let the mock "find" a
  provision in a text.

- priors:

  `model_mock()`: named vector, the share of documents (0-1) the mock
  believes contain each provision; unnamed provisions get 0.5.

- leak:

  `model_mock()`: how strongly beliefs leak into reading. The mock holds
  a belief per document (its prior plus a random document effect); for a
  text that lacks a provision it says "present" with probability
  `leak * belief`. Questions without text must come before questions
  with text in the same session for the beliefs to carry over.

## Value

An object of class `absentia_model`.

## Details

- `model_ollama()`: a local model served by
  [Ollama](https://ollama.com). Nothing leaves the computer, so this is
  the choice for confidential documents.

- `model_anthropic()`: Claude through the Messages API (key in
  `ANTHROPIC_API_KEY`).

- `model_openai()`: any OpenAI-compatible endpoint: OpenAI, Google
  Gemini (`https://generativelanguage.googleapis.com/v1beta/openai`),
  Mistral (`https://api.mistral.ai/v1`), OpenRouter
  (`https://openrouter.ai/api/v1`, many models behind one key),
  Together, Groq, or a vLLM or LM Studio server.

- `model_function()`: any R function `f(system, prompt)` that returns
  the answer text, e.g. a wrapper around an 'ellmer' chat or an
  institute's own server.

- `model_mock()`: a simulated model with known presumptions, for testing
  a pipeline offline.

## See also

[`ask_models()`](https://lisalechner.github.io/absentia/reference/ask_models.md)

## Examples

``` r
m <- model_mock(desta_core, priors = c(dispute_settlement = 0.9, anti_dumping = 0.8))
m
#> <absentia_model> mock 
#>   provider: mock
#>   leak: 0.5
#>   seed: 1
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
