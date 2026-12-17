---
description: Answerers and model plugins of your own - a class conforming to By, ByStreams or ByChooser that answers a by function, what a ByCall carries, decoding a reply (CodecError), standing in for the model in tests (a dyn By global), a parameter the answerer takes whole, an answerer that streams, a model plugin for another provider (Model, ModelRequest, ModelReply, Reads), and how by differs from Python and the reference design.
keywords: answerer, By, dyn By, stand-in, fake model, mock, test without a model, ByCall, ByStreams, ByChooser, ByChoice, Shown, Model, ModelRequest, ModelReply, Reads, Stop, model plugin
---
# Answerers and model plugins of your own

A `by` function is answered by a value of any class that conforms to `By`
([By and sem](by-and-sem.md)), and the built-in `llm` is one
([Asking a model: `llm`](llm.md)). This page is for writing one of your own,
and for a plugin that lets `llm` speak to another provider. A program that
asks a model through `llm` needs neither.

## Writing an answerer: `By`

An answerer is a class that conforms to `By`, an
[interface](interfaces.md) with one method. A program imports the interfaces,
`ByCall`, `ByTool`, `Shown`, `ByChoice`, `ByEvent`, `ByEventKind`, `ByEnd`,
`ByUsage`, `ByError`, `CodecError` and `Message` from `stdjac`
(`import from stdjac { By, ByCall }`). `File` is built in, and is not
imported (E2234).

| Name | What it is |
|---|---|
| `By` | The interface of an answerer that gives a result: `def invoke(call: ByCall) -> any abst;` |
| `ByStreams` | The interface of one that answers as it goes: `def stream(call: ByCall) -> Iterator[ByEvent] abst;` |
| `ByChooser` | The interface of one that chooses a walker's way: `def choose(choice: ByChoice) -> list[int] abst;` ([visit](visit.md#visit--by)) |
| `ByCall` | One call: `name: str`, `doc: str`, `args: dict[str, any]`, `arg_docs: dict[str, str]`, `files: dict[str, any]` (each `File` the arguments hold, by its name in them: `f: File = call.files["file-1"]`), `result_schema: dict[str, any]`, `decode: Callable[[any], any] \| None` (`None` for a streamed call) |
| `ByTool` | A tool ([Tools](by-and-sem.md#tools)): `name: str`, `doc: str`, `schema: dict[str, any]`, `call: Callable[[dict[str, any]], Shown]`, `alone: bool` (`False` for a `@reads` function's) |
| `Shown` | What a tool gave, as an answerer is shown it: `value`, the result as JSON, and the files it holds. `call.shows(shown)` gives the value with each file named in the call, the new ones added to `call.files` |
| `ByEvent`, `ByEventKind`, `ByEnd` | One event of a streamed call, what it says, and why the call ended ([A `by` function that streams](by-and-sem.md#a-by-function-that-streams)) |
| `ByUsage` | What an answerer used to answer ([What a call used](llm.md#what-a-call-used)) |
| `ByChoice` | The choice a chooser is asked to make; its fields are on [visit](visit.md#visit--by) |
| `ByError` | The exception an answerer raises when it cannot produce the result |

`invoke` returns the result through `call.decode`, which decodes a JSON value
as the declared type and raises `CodecError` (from `stdjac`) when it
does not fit. An answerer that takes tools declares a field for them
(`has tools: list[ByTool] = [];`), and what `by Canned(tools=[lookup])` gives
it are `ByTool`s. One class may conform to several of the interfaces, as
`llm`'s does.

This answerer has no model, and prints what the call carries:

```jac
import from stdjac { By, ByCall, ByTool }

enum Mood {
    HAPPY,
    SAD,
}

obj Verdict {
    has mood: Mood,
        score: int = 0;
}

sem Verdict.mood = "How the writer feels.";
sem Verdict.score = "0 to 10: how strongly.";

"""An answerer without a model, printing what a call carries."""
obj Canned(By) {
    has tools: list[ByTool] = [];

    def invoke(call: ByCall) -> any {
        print("name:", call.name);
        print("doc:", call.doc);
        print("args:", call.args);
        print("arg docs:", call.arg_docs);
        print("schema:", call.result_schema);
        tool = self.tools[0];
        print("tool:", tool.name, "|", tool.doc, "|", tool.call({"word": "day"}).value);
        return call.decode({"mood": "HAPPY", "score": 7});
    }
}

def lookup(word: str) -> str {
    return word.upper();
}

sem lookup = "Look a word up.";

def judge(text: str, strict: bool = False) -> Verdict by Canned(tools=[lookup]);

sem judge = "Judge the mood of a text.";
sem judge.text = "The text to judge.";

with entry {
    v = judge("what a day");
    print(v, v.mood.name);
}
```

```output
name: judge
doc: Judge the mood of a text.
args: {'text': 'what a day', 'strict': False}
arg docs: {'text': 'The text to judge.'}
schema: {'type': 'object', 'properties': {'mood': {'enum': ['HAPPY', 'SAD'], 'description': 'How the writer feels.'}, 'score': {'type': 'integer', 'description': '0 to 10: how strongly.'}}, 'required': ['mood']}
tool: lookup | Look a word up. | DAY
Verdict(mood=<Mood.HAPPY: 1>, score=7) HAPPY
```

A reply that does not fit the result type is refused when it is decoded:

```jac
import from stdjac { By, ByCall, CodecError }

obj Wrong(By) {
    def invoke(call: ByCall) -> any {
        return call.decode({"n": "seven"});
    }
}

obj Count {
    has n: int;
}

def count(text: str) -> Count by Wrong();

with entry {
    try {
        print(count("a b c"));
    } except CodecError as e {
        print("CodecError:", e);
    }
}
```

```output
CodecError: .n: expected an int, got 'seven'
```

## Standing in for the model in tests

A test that must not ask a model keeps the answerer in a global and replaces
it. `By` and `ByStreams` are interfaces, so the global is typed `dyn By`
(`By` alone is E1482), and `llm(...)` is both a `dyn By` and a
`dyn ByStreams`. The `by` expression is evaluated on every call, so the
function is answered by what the global holds when it is called. Each test
runs in a process of its own ([Tests](tests.md)), so what one test assigns
no other test sees:

```jac
import from stdjac { By, ByCall, ByError }

obj Reading {
    has shop: str,
        total: float;
}

def read(text: str) -> Reading by reader;

sem read = "Read a till receipt's text.";

glob reader: dyn By = llm(max_output_retries=2);

"""Answers each call with the same reply, or fails as the model's API would."""
obj Fixed(By) {
    has reply: dict[str, any] = {},
        asked: int = 0;

    def invoke(call: ByCall) -> any {
        self.asked += 1;
        if not self.reply {
            raise ByError("the model's API can't be reached: Connection refused");
        }
        return call.decode(self.reply);
    }
}

test "the reply is decoded as a Reading" {
    fixed = Fixed(reply={"shop": "Corner Shop", "total": 4.5});
    reader = fixed;
    assert read("CORNER SHOP 4.50").total == 4.5;
    assert fixed.asked == 1;
}

test "a failure reaches the caller as ByError" {
    reader = Fixed();
    try {
        read("?");
        assert False, "no ByError";
    } except ByError as e {
        assert "can't be reached" in str(e);
    }
}
```

```sh
neojac test receipts.jac
```

```text
receipts.jac: 2 passed
```

- **A stand-in fails as the model would by raising `ByError`.** A reply its
  `call.decode` refuses reaches the caller as `CodecError`, where `llm`
  raises `ByError` once its `max_output_retries` are used.
- **A streamed function is kept the same way**, in a `dyn ByStreams`
  global (`glob talker: dyn ByStreams = llm(tools=TOOLS,
  conversation=history);`), and its stand-in conforms to `ByStreams`, as
  `Echo` below does. A stand-in sees the conversation only if it is made
  with the same list (`talker = Scripted(conversation=history);`), and
  appends to it only if it does so itself; `llm` appends each call's turns
  ([Conversations](llm.md#conversations)).
- **Tests of another module that replace the global take it by an
  `include` wire** (`include receipts ++> main { reader }`): only the tests
  use it ([Module wiring](modules-wiring.md)).
- **A test annex (`receipts.test.jac`) sees its module's imports and no
  others:** a stand-in written there imports `ByCall` itself when the
  module does not (else E2018, `unknown type 'ByCall'`).

## A parameter the answerer takes whole

A parameter that the `by` expression passes whole as a keyword argument
(`by llm(conversation=history)`, `history` a parameter) is the answerer's. It
is not among the call's arguments (`ByCall.args`), and its `sem` is not among
`arg_docs`: the answerer is given the value itself, the same object the caller
passed. A parameter passed by position (`by chatter(history)`) or used inside
a larger expression (`tools=[r.read_file]`) is still an argument.

Here `r` is an argument and the owner of a tool, and `notes` is the
answerer's, which adds to the caller's list:

```jac
import from stdjac { By, ByCall, ByTool }

"""An answerer without a model: it calls its tool, and notes what
the tool gave."""
obj Canned(By) {
    has tools: list[ByTool] = [],
        notes: list[str] = [];

    def invoke(call: ByCall) -> any {
        print("args:", call.args);
        print("arg docs:", call.arg_docs);
        tool = self.tools[0];
        print("tool:", tool.name, "|", tool.doc);
        print("schema:", tool.schema);
        self.notes.append(call.shows(tool.call({"path": "a.py"})));
        return call.decode(self.notes[-1]);
    }
}

obj Reviewer {
    has repo: str;

    def read_file(path: str, lines: int = 3) -> str {
        return f"{self.repo}/{path}: {lines} lines";
    }
}

sem Reviewer = "A reviewer of one repository.";
sem Reviewer.repo = "Where the repository is.";
sem Reviewer.read_file = "Read the start of a file.";
sem Reviewer.read_file.path = "The file, from the repository's root.";

def review(r: Reviewer, path: str, notes: list[str]) -> str by Canned(
    tools=[r.read_file], notes=notes
);

sem review = "Review one file.";
sem review.r = "The reviewer.";
sem review.notes = "What was read.";

with entry {
    notes: list[str] = [];
    print(review(Reviewer(repo="/src"), "a.py", notes));
    print(notes);
}
```

```output
args: {'r': {'repo': '/src'}, 'path': 'a.py'}
arg docs: {'r': 'The reviewer.'}
tool: read_file | Read the start of a file.
schema: {'type': 'object', 'properties': {'path': {'type': 'string', 'description': "The file, from the repository's root."}, 'lines': {'type': 'integer'}}, 'required': ['path']}
/src/a.py: 3 lines
['/src/a.py: 3 lines']
```

## An answerer that streams: `ByStreams`

A class conforming to `ByStreams` answers a `by` function declared to give
`Iterator[ByEvent]` ([A `by` function that streams](by-and-sem.md#a-by-function-that-streams)).
Its `stream` is called with the `ByCall` and gives the events. The function
returns the iterator at once, and the answerer works as the caller reads it:

```jac
import from stdjac { ByCall, ByEvent, ByEventKind, ByStreams, ByUsage }

"""An answerer that answers as it goes, without a model: a word at a time."""
obj Echo(ByStreams) {
    def stream(call: ByCall) -> Iterator[ByEvent] {
        words = str(call.args["message"]).split();
        for w in words {
            yield ByEvent(kind=ByEventKind.TEXT, text=w.upper() + " ");
        }
        yield ByEvent(kind=ByEventKind.USAGE, usage=ByUsage(requests=1, output_tokens=len(words)));
        yield ByEvent(kind=ByEventKind.DONE, text=" ".join(words).upper());
    }
}

def shout(message: str) -> Iterator[ByEvent] by Echo();

sem shout = "Say the message again, louder.";

with entry {
    used = ByUsage();
    for event in shout("what a day") {
        if event.kind == ByEventKind.TEXT {
            print("text:", repr(event.text));
        } elif event.kind == ByEventKind.USAGE and event.usage is not None {
            used.add(event.usage);
        } elif event.kind == ByEventKind.DONE {
            print("done:", event.text);
        }
    }
    print(used.requests, used.output_tokens);
}
```

```output
text: 'WHAT '
text: 'A '
text: 'DAY '
done: WHAT A DAY
1 3
```

## Writing a model plugin

A plugin for another provider conforms to `llm.contract`'s `Model`
([Plugins](../apps/plugins.md#what-a-plugin-imports)):
`def ask(request: ModelRequest) -> Iterator[ByEvent] abst;`, after
`def open(host: dyn Host) abst;`, the first thing asked of it. `ask` makes one
request and gives its events: each piece of the answer's text as a `TEXT`
event, for a `live` request, and last a `DONE` whose `value` is the
`ModelReply`. The rounds of tool calls, the retries of a reply that does not
fit and conversations are stdjac's, the same for every plugin.

A plugin says which files its model reads, in `def reads -> Reads abst;`: a
`Reads` of `kinds`, each content type or family (`image/*`) with the most bytes
one such file may have, `most`, the most bytes of one request's files together,
and `files`, the most files of one request (0 for either is no limit). A plugin
whose model reads none returns `Reads()` and is never given a `MEDIA` part: a
call whose arguments hold a file raises `ByError` before `ask`. `reads` is what
version 2 of `llm`'s interface added, and a request's `model` what version 3
did: a plugin asks the model a request names, and its own where it names
none. A `MEDIA` part's
`name` is the file's name in the arguments, which a `TEXT` part before it says
too.

| Type | Holds |
|---|---|
| `ModelRequest` | `system`, the instructions; `messages: list[Message]`; `tools: list[ModelTool]` (each a `name`, a `doc` and a JSON `schema`); `result_schema`, which the answer must fit (`None` for text); `max_tokens`; `effort`; `answer_now`, when the model may call no more tools; `live`, when the answer is wanted as it is written; `model`, the model to ask in place of the plugin's own, or `""` |
| `ModelReply` | `message`, the model's (`TEXT` parts, `TOOL_CALL` parts, and `KEPT` parts for what only the provider reads back); `stop`, a `Stop` (`END`, `TOOLS`, `MAX_TOKENS`, `REFUSED`); `usage`, a `ByUsage` |

The text of a reply asked to fit a schema is the JSON value itself.

## Differences from Python and from the reference design

- **Python has no counterpart in the language**; a library call does this
  there, and its result is whatever the library returns. Here the result is
  decoded and checked as the declared type.
- **Here `llm` is built in**, and any class conforming to
  `By` may answer a `by` function. Which model `llm()` asks is the project's
  `llm` plugin, in `jac.toml`, where the reference design's byllm names a model in source;
  a call may pass a model's ID as data (`model`), on that plugin.
- **In the reference design a tool is a function named in `tools=[...]`, and
  byllm's `mark_serialize` and `parallelize` say how a round's calls run;
  here a tool is a `ByTool` value** made of a function or a method wherever
  one is given, and a function declared `@reads`, which the compiler holds
  to it, is what a round runs at once.
- **In the reference design byllm reports what a call cost, and compacts a long
  conversation; here a plugin prices a request by the rates `jac.toml`
  gives it,** and `latest_turns` cuts a conversation at its turns.
- **In the reference design `visit [-->] by llm();` takes whatever byllm returns; here the
  chooser conforms to `ByChooser`**, the nodes are a list of one node type,
  and the walker visits those chosen, in the order chosen.
- **In the reference design `sem x is "..."` is accepted; here the one spelling is `sem x =
  "...";`** (E0156).

## See also

- [By and sem](by-and-sem.md): what `by` does, tools, the events of a streamed call.
- [Asking a model: `llm`](llm.md): the answerer neojac ships, and its plugins' settings.
- [Interfaces](interfaces.md): `By` is an interface.
- [Plugins](../apps/plugins.md#what-a-plugin-imports): what a plugin imports.
