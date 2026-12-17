---
description: Asking a language model with the built-in llm - its arguments, what a failed call raises (ByError and its messages), rounds of tool calls, the anthropic and openai plugins and their settings in jac.toml, a class for each model a program asks ([llm.models.<Class>]), conversations (Message, latest_turns), and what a call used (ByUsage, on_usage, cost).
keywords: llm, LLM, language model, AI, ByError, ByUsage, cost, rates, on_usage, latest_turns, IterationContext, IterationAction, Effort, Message, conversation, system_prompt, ANTHROPIC_API_KEY, OPENAI_API_KEY, JAC_LLM_KEY, JAC_LLM_ADDRESS, JAC_LLM_MODEL, anthropic, openai, Gemini, pdf_part, more than one model, llm.models, a model's class, model router, model tiers
---
# Asking a model: `llm`

`llm(...)` asks a language model, as the answerer of a `by` function
([By and sem](by-and-sem.md)). `llm` is built in: a program says it
without importing it. It sends the function's
`sem` and its parameters' as the instructions and the arguments as JSON, asks
for a reply in the result's schema, runs the tools the model calls and gives
it their results, and decodes the final reply as the result type. It conforms
to `By`, to `ByStreams` and to `ByChooser`, so it gives a typed result,
streams an answer ([A `by` function that streams](by-and-sem.md#a-by-function-that-streams)),
and chooses a walker's way ([visit](visit.md#visit--by)). What a program names beside
it is imported from `stdjac`: `Effort`, `Message`, `IterationAction`,
`IterationContext`, `on_usage`, `latest_turns`, and `LLM`, the class of what
`llm(...)` gives.

Which model answers is not said in source. `llm` is an abstraction, and what
speaks to a model is the project's `llm` [plugin](../apps/plugins.md), named
in `jac.toml`: a function written `by llm()` is the same function under each.
A program whose user picks the model while it runs passes the model's ID as
data, `by llm(model=picked)`: the plugin, its address and its key are still the
project's. A program that asks more than one model declares a class for each,
and `jac.toml` binds each class to a plugin
([More than one model](#more-than-one-model)).

```jac
import from stdjac { ByError }

obj Ticket {
    has title: str,
        urgent: bool = False,
        tags: list[str] = [];
}

sem Ticket.title = "A short title for the support ticket.";
sem Ticket.tags = "Lowercase words naming the product areas involved.";

def triage(message: str) -> Ticket by llm(max_tokens=500, max_output_retries=2);

sem triage = "Turn a customer's message into a support ticket.";
sem triage.message = "The message as the customer wrote it.";

with entry {
    try {
        print(triage("The app crashes when I upload a photo."));
    } except ByError as e {
        print("could not triage:", e);
    }
}
```

`llm` takes these keyword arguments:

| Argument | Default | Meaning |
|---|---|---|
| `max_tokens` | 4000 | The most tokens one reply may have |
| `effort` | `Effort.DEFAULT` | How hard the model works at it, where its provider has such a setting: `Effort.LOW`, `Effort.MEDIUM`, `Effort.HIGH`, or the provider's own choice |
| `tools` | `[]` | A `list[ByTool]`: what the model may call ([Tools](by-and-sem.md#tools)), each described by its `sem` and its parameters' |
| `max_react_iterations` | 8 | Rounds of tool calls before the model must answer |
| `on_iteration` | `None` | A `Callable[[IterationContext], IterationAction]` called after each round of tool calls; returning `IterationAction.ABORT_WITH_SUMMARY` makes the model answer now |
| `max_output_retries` | 1 | How many times a reply that does not fit the result type is sent back to be corrected |
| `system_prompt` | `""` | Instructions said to the model before the function's `sem` |
| `conversation` | `None` | A `list[Message]`: the turns before this call ([below](#conversations)) |
| `select` | 1 | For `visit ... by`: how many of the nodes to choose, a number or a `(least, most)` pair |
| `intent` | `""` | For `visit ... by`: what the choice is for, said to the model |
| `model` | `""` | The model to ask, as its provider names it, in place of the plugin's `model` setting; `""` is the plugin's own. A model the provider does not serve raises `ByError` |

## When a call fails: `ByError`

A call raises `ByError` (from `stdjac`) when it gets no answer of its type. A
`ByError` is an exception with a message and nothing else: it has no status
or kind field, and `e.args` is the message alone. A streamed call raises it
where its events are read. A call that raises adds nothing to its
`conversation`.

The table is what a failed call says, for a person reading the failure. A
program catches `ByError` and does not branch on its text: the messages are
not a stable interface.

| `str(e)` | When |
|---|---|
| `ANTHROPIC_API_KEY isn't set` | The `anthropic` plugin has no key where the call runs. The program starts, and its first call raises. `openai` sends the request with no key, for a local server, so a missing key shows only as the API's refusal (below): to tell it from a wrong key, check `OPENAI_API_KEY` and `JAC_LLM_KEY` yourself |
| `the model's API answered <status>: <body>` | The API refused the request: 401 for a wrong key. It raises at once for any status but 408, 409, 429 and 5xx, and for those once the plugin's `retries` are used up (0 by default). `<body>` is the API's reply as it was sent, often JSON over several lines |
| `the model's API can't be reached: <reason>` | No connection (`<reason>` names the system's error, such as `Connection refused`), or nothing from the API for `timeout` seconds after it is asked (`timed out`) |
| `the model's API failed: <message>` | The API reported an error in the middle of a streamed reply |
| `<function>: the model declined this request` | The model refused |
| `<function>: the model's reply doesn't fit its result (<why>): <reply>` | The reply did not decode as the result type after `max_output_retries` corrections; `<reply>` is its first 300 characters |
| `<function>: file-1 is image/tiff, which the model does not read: ...` | A `File` among the arguments that the model's plugin does not read, or of more bytes, or more files, than it takes. No request is made |
| `[llm.anthropic] rates: ...`, `[llm.openai] pdf_part is ...` | A setting in `jac.toml` the plugin cannot use, at the first call |

## Rounds of tool calls

A reply that calls tools is a round. `llm` runs the round's calls, sends the
model all of their results together, in the order it asked, and asks again:
no tool is still running when the model is next asked.

- **A tool runs alone,** after the calls before it and before the calls
  after it, unless its function is declared [`@reads`](by-and-sem.md#tools-that-only-read-reads).
- **Consecutive `@reads` calls of a round run at once,** each as a task
  with the context variables of the thread that made the call. A round of
  two reads, a write and two more reads is the first two at once, then the
  write, then the last two at once.
- **A tool that raises** gives the model its failure as that call's result.
  The round's other calls are not stopped.
- **`on_iteration` is called after each round,** and `max_react_iterations`
  counts them.

## The model plugins

neojac ships two `llm` plugins. `anthropic`, the standard one, speaks
Anthropic's Messages API. `openai` speaks the OpenAI-compatible Chat
Completions API, which most other providers serve too. A project names
`openai` and points it at its provider:

```toml
[llm]
plugin = "openai"

[llm.openai]
address = "https://generativelanguage.googleapis.com/v1beta/openai"
model = "<a Gemini model>"
pdf_part = "image_url"
```

`pdf_part` is how `openai` sends a PDF: OpenAI's API takes one as a `file`
part, and Gemini's as an image part.

OpenAI's own API needs only a `model`. Another provider or local server with
an OpenAI-compatible API (Together, Groq, OpenRouter, Ollama, vLLM) is set up
as Gemini is here: its address and a model it serves.

Both take these settings, in `[llm.anthropic]` or `[llm.openai]`, and `pdf_part` is `openai`'s alone:

| Setting | Type | `anthropic`'s default | `openai`'s default | Meaning |
|---|---|---|---|---|
| `model` | `str` | `claude-sonnet-5-5` | `gpt-5-mini` | The model that answers, as its provider names it, unless a call passes `llm`'s `model`. `JAC_LLM_MODEL` where the program runs |
| `address` | `str` | `https://api.anthropic.com` | `https://api.openai.com/v1` | Where the API is, or a gateway to it: requests go to `<address>/v1/messages` for `anthropic` and `<address>/chat/completions` for `openai`. `JAC_LLM_ADDRESS` |
| `timeout` | `int` | 60 | 60 | Seconds the API may stay silent: to connect, and between the pieces of a reply |
| `retries` | `int` | 0 | 0 | How many times a request the API refuses for load (408, 409, 429, 5xx) or cannot be reached with is made again, after 2, 4, 8 ... seconds |
| `rates` | `dict[str, list[float]]` | `{}` | `{}` | What each model charges, by its name: four numbers, the dollars for a million tokens of input, of output, read from the cache and written to it |
| `pdf_part` | `str` | | `file` | How `openai` sends a PDF: as OpenAI's `file` part, or as an `image_url` part, which Gemini's API needs |
| `kinds` | `dict[str, int]` | PNG, JPEG, GIF and WebP of 5 MiB, PDF of 24 MiB | PNG, JPEG, GIF and WebP of 20 MiB, PDF of 24 MiB | The files the model reads: each content type, or a family of them (`image/*`), with the most bytes one such file may have. `JAC_LLM_KINDS`, as JSON |
| `files_bytes` | `int` | 25165824 | 33554432 | The most bytes the files of one request may have together |
| `files_count` | `int` | 100 | 500 | The most files one request may hold |
| `key` | `Secret` | `ANTHROPIC_API_KEY` | `OPENAI_API_KEY` | The API key, read from that variable of the environment where the program runs, or from `JAC_LLM_KEY`, and never written in `jac.toml`. Without one, `anthropic` raises `ByError` ([above](#when-a-call-fails-byerror)), and `openai` sends none, for a local server |

```toml
[llm.anthropic]
model = "claude-sonnet-5-5"
timeout = 30
rates = { claude-sonnet-5-5 = [2.0, 10.0, 0.1, 2.5] }
```

`rates` is what gives a `ByUsage` its `cost`: a request's tokens at the rate
of the model that answered it. The plugin holds no prices of its own, since
what a model charges is the project's to know: it differs by provider, by
platform and by date. A request whose model `rates` does not name has no
cost (`None`), and a rate that is not four numbers ends the first call with
`ByError`. A rate is flat: where a provider charges by a prompt's size or by
how long the cache keeps what is written, give the rate the program's
requests are charged.

What each does of its own:

- **`anthropic`** sends the instructions (the `system_prompt`, the `sem`s)
  marked for the API's prompt cache, so the requests of one call, and calls
  with the same instructions, read them from it: `ByUsage` counts those
  tokens apart. A request the model's safety classifiers decline re-runs on
  the API's default fallback model.
- **`openai`** asks for a reply that fits a schema in the API's strict mode,
  so the model fills in fields that have a default too. `effort` is sent as
  `reasoning_effort`, which only a reasoning model takes.

## More than one model

A program that asks more than one model (a small one to route, a strong one
to review, one on its own machine for what must stay there) declares a class
for each, deriving from `LLM`. A `by` function names the class, and `jac.toml`
says which plugin answers it.

```jac
import from stdjac { LLM, Effort }

obj Reviewer(LLM) {
    has effort: Effort = Effort.HIGH,
        max_tokens: int = 8000;
}

obj Fast(LLM) {}

def chat(message: str) -> str by llm();
def review(code: str) -> str by Reviewer();
def route(request: str) -> str by Fast();
def ask(question: str, picked: str) -> str by Fast(model=picked);
```

```toml
[llm]
plugin = "openai"

[llm.openai]
model = "<a model your key can use>"

[llm.models.Reviewer]
plugin = "anthropic"
model = "claude-sonnet-5-5"

[llm.models.Fast]
plugin = "openai"
model = "<a small, fast model>"
```

- **A class's fields are `llm`'s arguments.** What a class declares of them is
  what its calls are made with, as `Reviewer`'s effort is, and a call gives
  the rest: `Reviewer(tools=[lookup])`.
- **`[llm.models.<Class>]` binds a class to a plugin.** `plugin` names it, and
  the table's other keys are that plugin's settings
  ([above](#the-model-plugins)). The class has a plugin of its own, made the
  first time it is asked, from those settings and the plugin's defaults:
  nothing of `[llm.openai]` is `Fast`'s. Two classes may name one plugin, each
  with its address, so OpenAI's API, Gemini's and a local server are three
  classes on `openai`.
- **A class with no table is answered by the project's plugin,** as `llm()`
  is. The program above runs with neither table written, and a project gives
  a class a model of its own without a change to the source.
- **A class that derives from a class with a table is answered by that
  table's plugin,** until it has a table of its own:
  `obj Strict(Reviewer) {}` is answered as `Reviewer` is.
- **The environment gives one class's settings** where the program runs, as
  `JAC_LLM_<CLASS>_<SETTING>`: `JAC_LLM_REVIEWER_MODEL`,
  `JAC_LLM_FAST_ADDRESS`, `JAC_LLM_FAST_KEY`. A class's key is otherwise its
  plugin's own variable (`OPENAI_API_KEY`). `JAC_LLM_MODEL` and the others
  without a class's name are the project's plugin's alone.
- **`model` is a model's ID, asked of the class's plugin.** The model that
  answers a call is the first of these that is given: the `model` of the
  value after `by`, `JAC_LLM_<CLASS>_MODEL`, the table's `model`, the
  plugin's default. It is for an ID the program is given as it runs. An ID
  written in source is one its plugin must serve, whichever plugin `jac.toml`
  binds the class to.

A table `jac.toml` cannot bind is refused ([What is rejected](#what-is-rejected)).

## Conversations

`conversation` is the turns before the call, a `list[Message]`. The model
is sent them before the call's arguments, and when the call has answered, its own messages are appended to the list: the
arguments, each round of tool calls and their results, and the answer. The
caller that keeps the list keeps the conversation. A call that raises adds
nothing to the list.

| Name | Fields |
|---|---|
| `Message` | `role: str` (`"user"` or `"assistant"`), `parts: list[Part]` |
| `Part` | `kind: PartKind`, and by its kind: `text` for `TEXT`; `name`, `input` (the arguments, as the JSON text the model wrote) and `id` for `TOOL_CALL`; `id`, `text` (what the tool gave) and `failed` for `TOOL_RESULT`; `name` (its name in the arguments), `data` (the bytes) and `ctype` for `MEDIA` |
| `PartKind` | `TEXT`, `TOOL_CALL`, `TOOL_RESULT`, `MEDIA` |

`Message` is imported from `stdjac`.

A `Message` is an `obj` of sendable fields: a program may keep a
conversation in a node's field, and send it across a crossing.

A conversation grows with every call. `latest_turns(history, most)` (from
`stdjac`) gives the most recent of its turns that fit in `most` characters
of text and tool input: whole turns only, each from what the caller said to
the model's last word on it, so no tool call is parted from its result, and
never fewer than the latest turn. A program that keeps a long conversation
gives a call `latest_turns` of it, and keeps what the call adds.

<!-- example: not checked: it asks a model, which needs a key and the network -->
```jac
import from stdjac { ByError, ByEvent, ByEventKind, ByUsage, Message, on_usage }

def lookup(word: str) -> str {
    return word.upper();
}

sem lookup = "Look a word up.";

def chat(message: str, history: list[Message]) -> Iterator[ByEvent] by llm(
    conversation=history, tools=[lookup], system_prompt="Answer in one sentence."
);

sem chat = "Talk with the user.";

glob spent: ByUsage = ByUsage();

with entry {
    on_usage(lambda (used: ByUsage) { spent.add(used) });
    history: list[Message] = [];
    for turn in ["hello", "and again"] {
        try {
            for event in chat(turn, history) {
                if event.kind == ByEventKind.TEXT {
                    print(event.text, end="");
                } elif event.kind == ByEventKind.TOOL_CALL {
                    print(f"[{event.tool} {event.args}]");
                } elif event.kind == ByEventKind.DONE {
                    print();
                }
            }
        } except ByError as e {
            print("could not answer:", e);
        }
    }
    print(len(history), "messages kept,", spent.requests, "requests");
}
```

With a model that answers the first turn in one request and calls `lookup`
in the second, it prints the answers as they are written, and ends:

```text
Hi there
Looking. [lookup {'word': 'again'}]
It is AGAIN.
6 messages kept, 3 requests
```

`history` is passed whole to the answerer, so it is the answerer's and not an
argument the model is sent as JSON
([A parameter the answerer takes whole](by-and-sem.md#a-parameter-the-answerer-takes-whole)): the model is sent `message`.

## What a call used

`ByUsage` counts what an answerer used, a model's requests for one:

| Field | Counts |
|---|---|
| `requests: int` | The requests made |
| `input_tokens: int`, `output_tokens: int` | The tokens they read and wrote |
| `cache_read_tokens: int`, `cache_write_tokens: int` | The input tokens read from the model's cache, and written to it |
| `seconds: float` | The time the requests took |
| `model: str` | The model that answered |
| `cost: float \| None` | What the requests cost, in dollars, where the plugin was told what its model charges ([above](#the-model-plugins)); `None` where it was not |

Every count starts at 0 (`model` at `""`, `cost` at `None`). `total.add(more)`
adds `more`'s counts to `total`'s, and takes its `model` when it names one.
The `cost` of the two is their sum, and `None` when either has requests that
were not priced.

- **`on_usage(f)`** registers `f`, a `Callable[[ByUsage], None]`, for the
  whole program. It is called after each request any `llm()` makes, with
  what that request used, on the thread that made it. Its `cost` is what
  the request cost, where the plugin was told its model's rates
  ([above](#the-model-plugins)).
- **A streamed call** gives the same `ByUsage` in its `USAGE` events.
- **`on_iteration`** is given an `IterationContext`: `iteration`, the rounds
  of tool calls the call has made, and `usage`, what its requests have used
  so far, their `cost` among it: a program stops a call that has spent
  enough by answering `IterationAction.ABORT_WITH_SUMMARY`.

## What is rejected

| Code | When |
|---|---|
| E5158 | A table `[llm.models.<Class>]` named for no class of the program that derives from `LLM`, for `LLM` itself, for a class with type parameters, or for a name two such classes have; one with no `plugin` ([above](#more-than-one-model)) |
| E2366 | A class that derives from two classes `jac.toml` binds to a plugin each, neither of which derives from the other, and has no table of its own |

## See also

- [By and sem](by-and-sem.md): `by`, `sem`, tools, `@reads`, a `by` function that streams.
- [Answerers and model plugins of your own](by-answerers.md): an answerer that is no model, and a
  plugin for another provider.
- [Plugins](../apps/plugins.md): naming a project's `llm` plugin.
- [jac.toml](../reference/jac-toml.md): `[llm]` and `[llm.models.<Class>]`.
