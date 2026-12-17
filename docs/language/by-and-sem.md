---
description: Functions and methods a language model (an LLM) or another value answers (def f(...) -> T by llm();), the tools that make one an agent (ByTool values, and @reads for the ones a round runs at once), a File among the arguments, a by function that streams its answer, sem strings that describe declarations to them, and what is rejected. The built-in llm, its plugins and settings are on the page llm; an answerer or model plugin of your own on by-answerers.
keywords: by, sem, semantic string, agent, tool use, tools, ByTool, ByEvent, ByEventKind, ByEnd, media, image, PDF, vision, multimodal
grammar: sem_def, by_expr
---
# By and sem

A function declared with `by` in place of a body has its result computed by
the value it names, its **answerer**: `def triage(message: str) -> Ticket by llm();` asks a language
model for a `Ticket`. The compiler gives the answerer what it knows of the
function: its name, its arguments, the JSON schema of its result type and
the descriptions `sem` declarations attach to the function, its parameters
and the result's fields. The answerer's answer is decoded as the declared type
and checked, so the caller gets a `Ticket` or an exception, never text.

Two more forms hand work to an answerer. A `by` function declared to give
`Iterator[ByEvent]` is answered as the answerer goes, an event at a time
([below](#a-by-function-that-streams)). `visit <nodes> by <chooser>;` has an
answerer choose which of the nodes a walker goes to ([visit](visit.md#visit--by)).

The built-in `llm`, the plugins that speak to a model and their settings are on
[Asking a model: `llm`](llm.md). An answerer or a model plugin of your own is on
[Answerers and model plugins of your own](by-answerers.md).

## Syntax

```ebnf
sem_def ::= "sem" impl_target_name ("." impl_target_name)* "=" STRING+ ";"

by_expr ::= pipe ("by" by_expr)?
```

A `by` function is the `ability` production with `"by" expression` in place
of a block (see [Methods](methods.md)): `def name(params) -> T by e;`. A
method of an archetype may be one ([below](#a-method-answered-by)).

The `by` operator of an expression (`by_expr`) has its meaning in one
statement: `visit <nodes> by <chooser>;` ([visit](visit.md#visit--by)). In
any other expression it is E5090.

A `sem` names its target by a dotted path, as an [`impl`](impl.md) does,
and gives it a string; several adjacent strings are joined (`sem f = "One "
"sentence.";`). The statement ends with `;` (E0002) and the string follows
`=` (`sem x is "..."` is E0156).

| Target | Example |
|---|---|
| A function | `sem triage = "Turn a message into a ticket.";` |
| A function's parameter | `sem triage.message = "The message as written.";` |
| A class: an `obj`, `node`, `edge`, `walker` or `enum` | `sem Reviewer = "A reviewer of one repository.";` |
| An archetype's field | `sem Ticket.title = "A short title.";` |
| An enum's member | `sem Severity.CRITICAL = "Breaks production, loses data or leaks a secret.";` |
| A method | `sem Reviewer.read_file = "Read the start of a file.";` |
| A method's parameter | `sem Reviewer.read_file.path = "The file, from the repository's root.";` |

## What a `by` function does

`def f(a: A, b: B = d) -> R by e;` is a function whose body

1. evaluates `e`, which must give a value of a class conforming to the
   interface `By` (below), once per call. `e` is an expression of the
   module like any other: `llm` is built in, any other answerer is a
   name the module has, and a name it does not have is W2001. So a test
   may replace the answerer a global holds
   ([Standing in for the model](by-answerers.md#standing-in-for-the-model-in-tests));
2. encodes the arguments by their types, as `encode` (from `stdjac`) does,
   into a dict from parameter name to JSON value (an enum member by its name,
   an object as a dict of its fields). A `File` among them is not its bytes
   there: its place holds a name for it, and the file itself goes beside the
   arguments ([below](#a-file-among-the-arguments)). A parameter `e` hands the
   answerer whole is not among them
   ([below](#a-parameter-the-answerer-takes-whole));
3. calls that value's `invoke` with a `ByCall` holding the call's name, the
   function's `sem`, the arguments, the parameters' `sem`s, the files the
   arguments hold, the JSON schema of `R` with each field's `sem` as its
   description, and a decoder for `R`;
4. returns what `invoke` returns, as an `R`.

### A method answered `by`

A method declared with `by` is answered the same way. Its object is among
the arguments, as `self`, encoded as any object is, and `e` is evaluated
inside the method, so it may name `self`: an object's own methods are its
tools.

```jac
obj Reviewer {
    has repo: str;

    def read_file(path: str) -> str {
        return f"{self.repo}/{path}";
    }

    def review(path: str) -> str by llm(tools=[self.read_file]);
}

sem Reviewer.review = "Review one file of the repository.";
```

An ability (`can ... with entry`) is not answered `by` (E5090).

## Tools

A tool is a `ByTool`: something an answerer may call while it answers, with
a name, a description, the JSON schema of its arguments, and a function
that calls it with arguments given as JSON and gives its result as it is
shown: a `Shown`, whose `value` is the result as JSON.
An answerer keeps the tools it is given (`llm(tools=[lookup])`).

**A function, or a method of an object, given where a `ByTool` is taken is
its tool.** The compiler makes the `ByTool` there: its `name` is the
function's, its `doc` the function's `sem`, and its schema the parameters'
types, each described by its `sem`. A parameter with a default is not in the
schema's `required`, so the model may leave it out.

| Tool | Written | Called as |
|---|---|---|
| A function | `lookup` | `lookup(...)` |
| A method of an object | `r.read_file`, `self.read_file` | `r.read_file(...)`, on the object it was taken from |

A method tool is described by the method's `sem` and its parameters'
(`sem Reviewer.read_file`, `sem Reviewer.read_file.path`), and is named for
the method (`read_file`). Its object is one that is there: a method of an
object that may be `None` (`r: Reviewer | None`, not narrowed) is E5090.

A `ByTool` is a value like any other. A module keeps a list of them, a
function takes one, and lists of them are joined:

```jac
import from stdjac { ByTool }

def lookup(word: str) -> str {
    return word.upper();
}

sem lookup = "Look a word up.";

obj Shelf {
    has books: list[str] = [];

    def find(title: str) -> bool {
        return title in self.books;
    }
}

sem Shelf.find = "Whether the shelf holds a book.";

glob READING: list[ByTool] = [lookup];

def describe(tools: list[ByTool]) -> list[str] {
    return [f"{t.name}: {t.doc}" for t in tools];
}

with entry {
    shelf = Shelf(books=["Dune"]);
    tools = READING + [shelf.find];
    print(describe(tools));
    print(tools[0].call({"word": "day"}).value, tools[1].call({"title": "Dune"}).value);
    print(tools[1].schema);
}
```

```output
['lookup: Look a word up.', 'find: Whether the shelf holds a book.']
DAY True
{'type': 'object', 'properties': {'title': {'type': 'string'}}, 'required': ['title']}
```

What is a tool is a function with a body or a method called on its object,
whose parameters and result have a JSON schema. A generic function, an
`async` one, a generator, a static method or a C function is not (E1229,
where it is given).

### Tools that only read: `@reads`

A model may ask for several tool calls in one reply, a **round**. An
answerer runs a round's calls one at a time, in the order the model asked,
unless it is told that running them at the same time changes nothing:
`@reads` (from `jaclang.comptime`, a [decorator](decorators.md#the-facts))
declares that of a function, and its `ByTool` says so (`alone` is `False`).
`llm` runs consecutive `@reads` calls of a round at once
([Rounds of tool calls](llm.md#rounds-of-tool-calls)).

```jac
import subprocess;
import from jaclang.comptime { reads }
import from stdjac { ByTool }

glob posted: list[str] = [];

@reads
def read_file(path: str) -> str {
    shown = subprocess.run(["git", "show", "HEAD:" + path], capture_output=True, text=True);
    return shown.stdout;
}

def post_comment(body: str) -> str {
    posted.append(body);
    return "posted";
}

with entry {
    tools: list[ByTool] = [read_file, post_comment];
    print([(t.name, t.alone) for t in tools]);
}
```

```output
[('read_file', False), ('post_comment', True)]
```

The compiler holds the declaration (E1643): [Decorators](decorators.md#reads)
lists what a `@reads` function may not do, from changing an object it did not
make to walking a graph (`spawn`, `visit`). Leaving `@reads` off is always
safe.

### A parameter the answerer takes whole

A parameter passed whole as a keyword argument of a call in the `by` expression, as `history` is in
`def chat(message: str, history: list[Message]) -> str by llm(conversation=history);`, is the
answerer's, not the model's: it is not among the arguments sent as JSON, its `sem` is not sent, and
the answerer gets the caller's own object, so what it appends the caller sees. The call may be any
function that gives an answerer (`by chatter(conversation=history)`). A parameter passed by position
(`by chatter(history)`) or inside a larger expression (`tools=[r.read_file]`) is still an argument,
sent with the others
([An answerer of your own](by-answerers.md#a-parameter-the-answerer-takes-whole) shows what `ByCall` holds).

### A file among the arguments

A `File` ([Files](../apps/files.md)) in a `by` function's arguments is shown to
the answerer as the file it is: a picture, a PDF, a recording. It may be a
parameter, an item of a list, or a field of an object or a node, at any depth.

<!-- example: not checked: it asks a model, which needs a key and the network -->
```jac
obj Receipt {
    has shop: str,
        total: float;
}

def read_receipt(scan: File) -> Receipt by llm();

sem read_receipt.scan = "A photo of the till receipt.";

node Photo {
    has image: File,
        caption: str;
}

def pick_cover(album: list[Photo]) -> int by llm();
```

- **Where a `File` stood, the arguments hold its name in the call:**
  `{"file": "file-1", "size": 48213, "ctype": "image/png"}`. The names are the
  call's own, `file-1`, `file-2` and so on in the order the files are met, and
  a file that appears twice has one name. So what is said of a file (a
  parameter's `sem`, a caption beside it in a record) stays with it.
- **The file's `id` is never shown.** Whoever holds a file's `id` may read the
  file, and what a model is shown leaves the program.
- **A model reads what its plugin says it reads**
  ([The model plugins](llm.md#the-model-plugins)). A file of another type, or of more bytes,
  raises `ByError` before any request is made, wherever in the arguments it is.
- **A `File` whose bytes are not its type's is refused when it is made,** with
  `FileError`, not `ByError` ([Files](../apps/files.md#in-a-space)).

What an answerer is given of the files, a tool's result that holds one, and a
`File` in a page: [Shown to a model](../apps/files.md#shown-to-a-model).

### The result type

The result type is required, and must have a JSON schema: `int`, `float`,
`str`, `bool`, `None`, an enum (by its members' names), a `list` or `set`, a
`dict` with `str` keys, a union of one type and `None`, and an `obj`, `node`
or `struct` whose fields have one (a field without a default is required).
Another type (`any`, `bytes`, a `tuple`, a `walker`, a function value or a
type holding one) is refused at compile time, once, where the function is
declared. `Iterator[ByEvent]` is not a result's type: it asks for the answer
as a stream.

## A `by` function that streams

`def f(a: A) -> Iterator[ByEvent] by e;` asks the answerer for its answer as it
goes. `e` gives a value of a class conforming to `ByStreams`
([An answerer that streams](by-answerers.md#an-answerer-that-streams-bystreams)), whose
`stream` is called with the `ByCall` and gives the events. The call has no
result type: its answer is text, and the `ByCall` carries no `result_schema`
and no `decode`. The arguments and the `sem`s are as for any `by`
function.

The function returns the iterator at once, and the answerer works as the
caller reads it.

An event is a `ByEvent`. Its `kind`, a `ByEventKind`, says which of its
fields it carries:

| `kind` | Says | Fields |
|---|---|---|
| `TEXT` | The next piece of the answer | `text` |
| `TOOL_CALL` | The answerer calls a tool | `tool` (its name), `args` (its arguments, by name), `call_id` (a name for this call) |
| `TOOL_RESULT` | What that call gave | `tool`, `call_id`, `result` (a `str`) |
| `USAGE` | What one request took | `usage` (a `ByUsage`) |
| `DONE` | The call is answered | `text` (the whole answer), `ended` (a `ByEnd`: why it ended) |

`ByEnd` says why a call ended:

| `ByEnd` | The call ended because |
|---|---|
| `ANSWERED` | The answerer had its answer |
| `STOPPED` | The program told it to answer now (`llm`'s `on_iteration`) |
| `ROUNDS` | It had used the rounds of tool calls it may make (`llm`'s `max_react_iterations`) |
| `CUT` | The answer ran past the most tokens a reply may have: it is what was written of it |

With `llm`, `def chat(...) -> Iterator[ByEvent] by llm(...);` asks the API for
its reply as it is written. The events of one call, in order:

- for each request it makes: a `TEXT` for each piece of text as the model
  writes it, then a `USAGE`; when the model called tools, a `TOOL_CALL` for
  each, the tools run, and a `TOOL_RESULT` for each, and the next request
  follows;
- then one `DONE`, whose `text` is everything the model said in the call
  and whose `ended` says why it ended.

[Conversations](llm.md#conversations) has a streamed call with a tool.

A `ByEvent` holds `any`s (a tool's arguments), so it is not sendable and
does not cross between spaces. A server's endpoint that passes an answer on
as it comes is a stream of a type of its own
([Serving a space](../apps/server.md#streams)), here of the answer's pieces:

```jac
import from stdjac { ByEvent, ByEventKind }

def answer(question: str) -> Iterator[ByEvent] by llm();

sem answer = "Answer the question.";

def:pub ask(question: str) -> Iterator[str] {
    for event in answer(question) {
        if event.kind == ByEventKind.TEXT {
            yield event.text;
        }
    }
}
```

## What `sem` strings are read by

A `sem` is a description for whatever reads declarations: it does not change
what the program computes. `sem Doc.title = "The document's title.";` gives
`title` no value: `Doc().title` is still its default.

- A `by` call reads the function's `sem` (as `ByCall.doc`), its parameters'
  (`arg_docs`), the `sem`s of the result type's fields (the schema's
  `description`s) and each tool's and its parameters': a function's, or a
  method's for a tool that is a method. An enum's schema says what each
  member with a `sem` means (`CRITICAL: Breaks production, ...; LOW: ...`),
  after the `sem` of the field or parameter that holds it.
- `visit ... by` reads the `sem`s of the classes it shows the chooser, the
  walker's, the nodes' and the edges', and of their fields
  ([visit](visit.md#visit--by)).
- [Compile-time reflection](reflection.md) reads them as the `doc` of
  `fields(T)`, `params(f)` and each of `members(T)`.

A `sem` is written in the module that declares its target, and names
something that module declares: one that names no class, function, method,
parameter, field or enum member is E2018, and one for a name imported from another module is E2198
(it would be read by nothing, since a target's `sem`s are looked for where
the target is declared). A docstring is not a `sem`: it documents the code
for its reader, and a `sem` describes the declaration to an answerer.

## What is rejected

| Code | When |
|---|---|
| E0033 | A `by` function with no return type |
| E1229, E0109 | A `by` function whose result type has no JSON schema |
| E1229, E0109 | A `File` in what a model writes: a `by` function's result type, or a tool's parameter ([above](#a-file-among-the-arguments)) |
| E5090 | `by` on an ability, an `impl` with a `by` body, the `by` operator in an expression (`a by b`) anywhere but a `visit` statement, a tool that is a method of an object that may be `None` |
| E1229 | A function given as a tool that is not one: a generic function, an `async` one, a generator, a static method |
| E1001 | Something given as a tool that is no function or method: `tools=["lookup"]` |
| E1643 | A `@reads` function that changes what it did not make ([above](#tools-that-only-read-reads)) |
| E1053 | An answerer that does not conform to the interface its use asks for: `By` for a result, `ByStreams` for `Iterator[ByEvent]`, `ByChooser` for `visit ... by` |
| W2001 | A `by` expression that names what the module does not import |
| E0156 | `sem x is "..."` |
| E2018 | A `sem` whose target is no class, function, method, parameter, field or enum member: a member the enum does not have, for one |
| E2198 | A `sem` for something another module declares |
| E0002 | A `sem` without its `;` |

```jac
# expect: E0033
def summarize(text: str) by llm();
```

```jac
# expect: E0109, E1229
def draw(what: str) -> File by llm();
```

```jac
# expect: E5090 x2
walker Tour {
    can go with Root entry by llm();
}

def plain(q: str) -> str;

impl plain(q: str) -> str by llm();
```

```jac
# expect: E1229 x2, E0109 x2
def pair(text: str) -> tuple[int, int] by llm();

def scorer(text: str) -> Callable[[int], int] by llm();
```

```jac
# expect: E2018 x2, E2198
import from os { getcwd }

obj Doc {
    has title: str = "";
}

sem Doc.heading = "Doc declares no field or method of this name.";
sem Article.title = "Nothing here is named Article.";
sem getcwd = "Declared in another module.";
```

```jac
# expect: E2018 x2
enum Mood {
    HAPPY,
    SAD,
}

obj Desk {
    def look(word: str) -> str {
        return word;
    }
}

sem Mood.CALM = "Mood has no member of this name.";
sem Desk.look.page = "look has no parameter of this name.";
```

```jac
# expect: E5090, E1001
obj Desk {
    def look(word: str) -> str {
        return word;
    }
}

def ask(d: Desk | None, word: str) -> str by llm(tools=[d.look]);

def name(word: str) -> str by llm(tools=["look"]);
```

```jac
# expect: E1643 x2
import from jaclang.comptime { reads }

glob asked: int = 0;

obj Shelf {
    has taken: list[str] = [];

    @reads
    def take(title: str) -> bool {
        self.taken.append(title);
        return True;
    }
}

@reads
def count(word: str) -> int {
    asked += 1;
    return asked;
}
```

```jac
# expect: E1053
import from stdjac { By, ByCall, ByEvent }

obj Plain(By) {
    def invoke(call: ByCall) -> any {
        return call.decode("done");
    }
}

def chat(message: str) -> Iterator[ByEvent] by Plain();
```

```jac
# expect: E0156
obj Doc {
    has title: str = "";
}

sem Doc.title is "The document's title.";
```

```jac
# expect: W2001, E5090
def title(text: str) -> str by Plain();

with entry {
    y = 3 by 4;
}
```

## See also

- [visit](visit.md#visit--by): `visit <nodes> by <chooser>;`.
- [Reflection](reflection.md): `fields`, `params` and their `doc`.
- [Interfaces](interfaces.md): `By` is an interface.
- [Impl blocks](impl.md): the dotted paths a `sem` shares with `impl`.
- [Asking a model: `llm`](llm.md): `llm()`'s arguments, `ByError`, the plugins and their
  settings, more than one model, conversations, what a call used.
- [Answerers and model plugins of your own](by-answerers.md): `By`, `ByCall`, `ByStreams`, a
  model plugin, and how `by` differs from Python and the reference design.
- [Decorators](decorators.md#reads): `@reads` and what E1643 holds it to.
- [Files](../apps/files.md#shown-to-a-model): what a model is shown of a `File`.
