# absentia

**Check what a language model presumes before it reads.**

Ask a language model whether a document contains something, and it tends to answer from what
documents of that kind usually contain. Where a provision is common, the model claims it even when
the text lacks it. Absence gets disguised exactly where presence is expected.

`absentia` measures this with little data and little compute, in two steps.

| | What it asks | What you need | Cost |
|---|---|---|---|
| **Step 0: presumption profile** | Without any text: how likely is each provision in this document? | 20–30 document descriptions, the true shares (yours or a reference) | ~100 short calls: minutes locally, cents through an API |
| **Step 1: disguise test** | With the text, after one provision was removed: does the model still claim it, especially where it expected it? | 10–20 documents, no coding by hand | a few hundred calls; with excerpts, an hour locally |

Step 0 tells you whether a model **knows** what is usual. Step 1 tells you whether that knowledge
**leaks** into reading. The two are different: a model can guess the frequencies almost perfectly
and still read badly. For finding absences, what matters is the leak.

## Five lines

```r
library(absentia)
m   <- list(model_ollama("gemma4:26b"), model_anthropic("claude-sonnet-5-5"))
ab  <- ablate_docs(my_docs, desta_core, excerpt = 30000)          # remove each provision once
qs  <- dplyr::bind_rows(expectation_items(my_docs, desta_core), reading_items(ab, desta_core, "a trade agreement"))
ans <- ask_models(qs, m, "answers.jsonl")                          # resumable, everything recorded
disguise_test(ans, ablation_truth(ab)); plot_presumptions(presumption_profile(ans, desta_core_shares))
```

`my_docs` is a data frame with `id`, `description` (e.g. *the free trade agreement between Chile
and Korea, signed in 2003*) and `text`.

## What you get

* **Bias**: does the model expect provisions more often than they occur (percentage points)?
* **Error** and **ranking**: how close are its expectations, and does it know which provisions are common?
* **Placebos and wording**: does it say yes to provisions no document has, and do "contains" and
  "lacks" give the same answer? Both separate a presumption from plain agreement with the question.
* **False presence and false absence** with text.
* **Leak**: within the same provision, how much more often the model claims an absent provision when
  it expected it (difference in percentage points, odds ratio with document-clustered errors).
* **Mentions**: with `mentions = c("keep", "remove")` the deletion test also removes every sentence
  that names the provision, which separates "documents like this have it" from "the text names it".

## How the deletion test creates the truth

`ablate()` splits a document at its article headings, removes the article(s) whose title matches the
provision, renumbers the remaining articles and the references to them, and drops sentences that
referred to the removed article. In the edited text the provision is absent by construction; no one
has to code anything. Check the edits with `ablation_report()` before sending them.

## Your own models

You choose the models; any mix works in one run, and each gets its own row and dot.

```r
models <- list(
  model_ollama("llama4:scout", num_ctx = 65536, label = "Llama 4 Scout"),        # local
  model_anthropic("claude-sonnet-5-5", label = "Claude Sonnet 5.5"),
  model_openai("gpt-6-luna", temperature = NULL, max_tokens_field = "max_completion_tokens",
               label = "GPT-6 Luna"),
  model_openai("gemini-3-flash", label = "Gemini 3 Flash",
               base_url = "https://generativelanguage.googleapis.com/v1beta/openai",
               api_key = Sys.getenv("GEMINI_API_KEY")),
  model_openai("mistralai/mistral-large", label = "Mistral Large",            # via OpenRouter
               base_url = "https://openrouter.ai/api/v1", api_key = Sys.getenv("OPENROUTER_API_KEY")),
  model_function(function(system, prompt) my_own_call(system, prompt), name = "My model"))
```

(Model names are examples; use whatever your provider lists.)

* `model_ollama()`: anything Ollama serves, on your own computer.
* `model_anthropic()`: Claude.
* `model_openai()`: every service with an OpenAI-compatible endpoint: OpenAI, Gemini, Mistral,
  OpenRouter (hundreds of models behind one key), Together, Groq, a vLLM or LM Studio server.
  `extra = list(...)` passes provider-specific settings; `temperature = NULL` for models that refuse one.
* `model_function()`: anything else, e.g. a Hugging Face model or an 'ellmer' chat: write a function
  that takes the system prompt and the question and returns the answer text.
* `model_mock()`: a simulated model with known presumptions, for testing.

Every answer is stored with the model's settings, the system prompt, tokens and time;
`estimate_load()` tells you calls, tokens and cost before you send anything.

**Confidential documents:** use a local model. `ask_models()` sends exactly the prompts you give it
to exactly the models you list.

## Reference

Lechner, Lisa (2026). I Didn't Say It, but You Said I Said It: Do Language Models Disguise Absence?
