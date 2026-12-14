---
name: building-an-app
description: Use when creating or changing a neojac app made of spaces - an archwire.jac with graph spaces, a server whose functions and walkers are HTTP endpoints, a command-line app that calls it, neojac run, the app's kept data and --fresh, and deploying with environment variables.
---
# Building an app from spaces

## When to use this

Use it when a project should become a server, or a program that calls one: anything that touches
`graph spaces` in `archwire.jac`, `neojac run <app>`, endpoints, access tags (`:pub`,
`:prot`), `.jac/data`, or `dist/`.

Load `writing-jac` first. Pages on top of the server: then `pages-and-components`. A language
model, an agent or a chat that streams: `language-models-and-agents`. A project of one program,
with its tests and settings: `starting-a-project`. An app that keeps more than one kind of thing,
joined to each other (orders and their items, people and their teams): read `modelling-with-graphs`
before you write the server's module.

## Before you start

```sh
neojac docs apps/index        # the terms: space, host, app, crossing
neojac docs graph spaces      # the archwire's spaces block
neojac docs crossings         # access tags, what crosses, remote spaces
```

`jac.toml` marks the project's root; `archwire.jac` beside it holds the spaces. Read an existing
archwire before adding to it: `neojac build` with no app builds every app it declares.

**Never write `human_mode = true`.** If the project's `jac.toml` says it under `[project]`, switch
the project over before you change anything else:

1. Remove `human_mode`, and the `[check.lint]` `ignore` and `exclude` it allowed.
2. Run `neojac fmt --fix .` at the project's root.
3. Run `neojac check`, and fix by hand what it still reports.

From then on the project keeps the rules every project keeps. Never write `kind = "fixtures"` to
get out of them either: that is for a compiler's test programs.

Every project is held to the `"clean"` rules, and that is intended: `check`, `build`, `run` and
`test` report every comment, every docstring but the one a module's file opens with, and every
body written inline (W3050, W3051, W3055), and `neojac fmt --fix` rewrites the code to them,
moving bodies into `impl/<module>.impl.jac` and deleting those comments and docstrings. The steps
below write bodies inline to be short: run `neojac fmt --fix` before `check`, or lay the project
out as `starting-a-project` does. What a module, a layer or an edge rule is for goes in its own
docstring, a summary of 120 characters at most and, after a blank line, whatever more a reader
must know (`neojac docs layer`): every module and every layer has one (E2377, E2376). Never write any other comment or docstring: why the code is as it is goes in the commit message, and what a
reader must know in the project's README or docs. Where the project's `jac.toml` says
`notes = true` under `[fmt]`, it goes in `notes/<module>.md` instead, under the declaration's
heading, and `fmt --fix` moves what a comment or a docstring said there.

## Steps

1. **Place the module, and declare a space and an app** in `archwire.jac` at the root.
   `graph layers` places each module as a box: by its name (`notes;`), or in a layer, which
   groups boxes; a space holds modules on a host; an app whose spaces have no `entry` serves
   them, and one with an `entry` serves when that code calls `serve()` (`neojac docs hosts`).
   Keep the shape every project is held to: a project of four boxes or fewer has no layer and
   lists its modules at the top of `graph layers`; a layer holds two boxes or more, a level ten
   at most, and each layer opens with a docstring that says what it owns; a project of 5 to 16
   boxes has layers at the top only.

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph layers {
    notes;
}

graph spaces {
    space api: native { notes; }

    app api { run api; }
}
```

Do not name an app, space or function after a keyword (`report`, `by`, `visit`...): E0013.

2. **Write the space's module** (`notes.jac`), opening with its docstring. Every `:pub` or
   `:prot` function or walker at its top level is an endpoint. `:pub` is anyone, `:prot` a
   signed-in caller, no tag only the project's own programs.

```jac
"""The notes server: a greeting anyone may ask for, and each caller's notes and their tags, kept under their root."""

node Note {
    has text: str;
}

node Tag {
    has name: str;
}

edge Tagged: Note --> Tag {}

def:pub greet(name: str, punct: str = "!") -> str {
    return "hello " + name + punct;
}

walker:pub AddNote {
    has text: str,
        tag: str = "inbox";

    can add with Root entry {
        note = here ++> Note(text=self.text);
        found = [here --> [?:Tag, name == self.tag]];
        note +>:Tagged:+> (found[0] if found else here ++> Tag(name=self.tag));
        report [n.text for n in [here --> [?:Note]]];
    }
}

walker:prot MyNotes {
    has tag: str = "inbox";

    can show with Root entry {
        report [n.text for n in [here --> [?:Tag, name == self.tag] <-:Tagged:<-]];
    }
}
```

   An app that keeps several kinds of thing joined to each other models them the way the
   example keeps notes and tags (`modelling-with-graphs` has the rest):

   - **A node type per kind of thing** (`Note`, `Tag`), not a `kind` field on one type.
   - **An edge type per relationship**, with its endpoints and any fields in its braces
     (`{ has since: int = 0; }`), connected with `a +>:Tagged:+> b`. `[a ->:Tagged:->]` reads
     it, `[b <-:Tagged:<-]` reads it backward, and `[edge a ->:Tagged:->]` gives the edges
     with their fields. Owning is a relationship too: an order's items hang off it by
     `order +>:Holds:+> item`. Only a top node hangs off `root` with a plain `++>`.
   - **A link between two of the app's own nodes is an edge, not an id**, also from a record
     kept in a list on a node: such a record is a node itself, with an edge to what it points
     at. An id is for what leaves the graph, such as a page asking for one node or another
     process; `jobj(id)` (from `stdjac`) finds the node again.
   - **Nodes picked by their fields are a filter, not a loop or a comprehension with an `if`**.
     It gives every match, takes several conditions, and works after a typed edge:
     `[here --> [?:Tag, name == self.tag]]`, `[order ->:Holds:-> [?:Item, sent == True, qty > 1]]`.

3. **Check, then run it.** `neojac check api` prints nothing when the app is right.
   `neojac run api` builds what changed and starts it. Pick a free port:

```sh
JAC_API_LISTEN=127.0.0.1:8301 neojac run api      # prints: listening on http://127.0.0.1:8301/
```

Ctrl-C stops it. `neojac run` becomes the app's program, with the same process id, so in the
background keep that id and stop the server by it:

```sh
JAC_API_LISTEN=127.0.0.1:8301 neojac run api > api.log 2>&1 &
API_PID=$!
until grep -q "listening on" api.log; do kill -0 $API_PID || break; sleep 1; done
kill $API_PID           # SIGTERM: the server stops at once; what it kept stays kept
```

The process is the program in `dist/`: `dist/api-<platform>` while the app is native code and its
pages, which are inside the program, and `dist/api-<platform>/api` once it uses Python or npm
packages (`neojac build` prints the path). `ps` names it by that file, never `neojac`. Stop it by the id you kept, not by a
name: `pkill -f <pattern>` can match the shell that runs it. A job a script starts with `&`
ignores SIGINT, so use `kill`'s default, SIGTERM.

4. **Call the endpoints.** Functions are `POST /__jac/call/<space>/<module>/<name>` with
   `{"args": {...}}`; walkers are `POST /__jac/spawn/<space>/<module>/<name>` with
   `{"fields": {...}}`:

```sh
curl -X POST http://127.0.0.1:8301/__jac/call/api/notes/greet -d '{"args": {"name": "jac"}}'
curl -X POST http://127.0.0.1:8301/__jac/spawn/api/notes/AddNote -d '{"fields": {"text": "milk"}}'
curl -X POST http://127.0.0.1:8301/__jac/auth/register -d '{"username": "amy", "password": "longenough"}'
curl -X POST http://127.0.0.1:8301/__jac/spawn/api/notes/MyNotes -H "Authorization: Bearer <token>"
```

5. **Add a program that calls the server** (a crossing). Give it a space with an `entry`, wire
   the server's names into it in `graph import`, and put the types both sides use in a module
   no space holds (`model.jac`, here `obj Summary { has count: int; has newest: str; }`, under
   its docstring). Three modules are a project of three boxes, which has no layer: place each
   new module by its name at the top. The wires between them say it all, so they need no edge
   rule, and a rule between modules alone is E2375. Once it has five boxes or more it may group
   them in layers, and a wire into or out of a layer then needs an edge rule (E2099 gives it).

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph layers {
    model | notes | client;
}

graph spaces {
    space api: native { notes; }
    space cli: native { entry client; }

    app api { run api; }
    app cli { run cli; }
}

graph import {
    notes ++> client { AddNote, greet, count_notes }
    model ++> notes | client { Summary }
}
```

`notes.jac` gains the untagged function. A caller with only the deployment's key is no account,
so it reads `root.shared`, not `root`:

<!-- example: not checked: Summary comes from model.jac through the archwire's wire -->
```jac
def count_notes -> Summary {
    notes = [root.shared --> [?:Note]];
    return Summary(count=len(notes), newest=notes[-1].text if notes else "");
}
```

`client.jac` calls the server's names as local functions; a failed call raises a `RemoteError`:

<!-- example: not checked: its names come from another space through the archwire's wires -->
```jac
"""The command line that calls the notes server: a greeting, a note added, and the notes' summary."""

import from stdjac { RemoteError }

with entry {
    try {
        print(greet("amy"));
        print((root spawn AddNote(text="from the cli")).reports);
        s: Summary = count_notes();
        print(s.count, s.newest);
    } except RemoteError as e {
        print("failed:", type(e).__name__, e.detail);
    }
}
```

`count_notes` is untagged, so only a caller with the deployment's key may call it. Give the cli
app the server's URL in `jac.toml`:

```toml
[apps.cli.remote]
api = "http://127.0.0.1:8000"
```

6. **Build and run both** with the same key, overriding the URL where it runs. The server here
   is the built program itself, kept and stopped by its process id as in step 3:

```sh
neojac build            # prints each artifact's path: dist/api-<platform>, dist/cli-<platform>
JAC_DEPLOY_KEY=s3cret JAC_API_LISTEN=127.0.0.1:8301 dist/api-macos-aarch64 &   # your platform's name
API_PID=$!
JAC_DEPLOY_KEY=s3cret JAC_REMOTE_API=http://127.0.0.1:8301 neojac run cli
kill $API_PID
```

7. **Mind the data.** A serving app keeps every node reachable from a root in
   `.jac/data/<app>/` (`graph.db`, `accounts.db`), committed after each call. A field added
   without a default makes the next start refuse the kept data; give it a default, or start
   empty with `neojac run api --fresh` (the old data is moved aside, not deleted).

   The server answers its calls at once, each on a thread of its own, on one graph and the
   module's globals. Guard state that a call reads and then writes with a
   `threading.Lock` (`with lock { ... }`). A call that runs long, or a stream, calls `commit()`
   from `stdjac` where its work so far should be kept.

   For progress, or an answer that comes in pieces, return an iterator in place of having the
   caller poll: `def:pub steps(count: int) -> Iterator[Step]` is a stream, whose items the server
   sends as the function yields them. A native caller reads it with `for`, a page with
   `async for`.

8. **Deploy** the artifact in `dist/`; it needs nothing installed. Set per machine
   `JAC_<APP>_LISTEN`, `JAC_<APP>_DATA`, `JAC_REMOTE_<SPACE>` (names uppercased), `JAC_DEPLOY_KEY`.
   An app of native spaces alone is one file: the sign-in pages at `/__jac/auth/` (a program's
   sign-in, mailed links), and any library's pages, are inside the program.

   A desktop app (one that runs a browser space, or whose program calls `show()`) builds what its
   platform installs instead: `dist/<app>-<platform>.deb` on Linux, `-setup.exe` on Windows (from
   any system, with `--target windows-x86_64`), `.dmg` on macOS (on a Mac only). Give it
   `name`, `identifier`, `version`, `publisher` and a square PNG `icon` of 1024 pixels under
   `[apps.<app>]`; run it while you work with `neojac run`, which installs nothing
   (`neojac docs installing`).

## What a correct result looks like

- `neojac check api` prints nothing; `neojac run api` prints `listening on http://127.0.0.1:8301/`.
- The `greet` call answers `{"ok": true, "data": "hello jac!"}`; the spawn answers
  `{"ok": true, "data": {"fields": {"text": "milk"}, "reports": [["milk"]]}}`.
- `MyNotes` without a token answers `{"ok": false, "kind": "rejected", "detail": "This needs a signed-in caller."}`.
- The cli prints `hello amy!`, the reports, then `<count> from the cli`. Without the key it
  prints `failed: RemoteRejected an internal endpoint`; with no server, the detail is the
  connection's own error: `failed: RemoteUnavailable <urlopen error [Errno 61] Connection refused>`
  on macOS (the number is the system's). Stop every server you start before you
  finish.

## Mistakes to expect

| Code or message | Means | Fix |
|---|---|---|
| E1212 | An app reaches a space it does not run, with no URL | Add `[apps.<app>.remote]` in `jac.toml` |
| E1146 | A wired name the consuming module never uses | Drop it from the wire's payload, or use it |
| E1182 `'Summary', which f()'s signature names, is not wired into 'client'` | The result's type is not known where it is called | Add the wire the message gives and annotate: `s: Summary = f()` |
| E1144 | A module under the archwire writes `import` of a project module | Delete the import; add a `++>` wire |
| E2201 | A module is placed nowhere, in an `archwire.jac` with a `graph layers` block | Name it in the layer it belongs to, or by its name at the top: `client;` |
| E2099 | A wire into or out of a layer that no rule admits | Add the rule the message gives, `edge Name: source --> target;` |
| E2375 | An edge rule between modules alone | Delete it: the wire says it |
| E2377 | A module whose file does not open with a docstring | Open it with what the module owns, in a first paragraph of 120 characters at most |
| E2381, E2379 | A layer in a project of four boxes or fewer | Place its modules by their names at the top of `graph layers` |
| E1211 | `:pub` or `:prot` in a module no space holds | Move it into a space's module, or drop the tag |
| E1210 | A browser, hermes or node space calls an untagged endpoint | Tag it `:pub` or `:prot` |
| E0013 | An app, space or function named after a keyword | Rename it |
| 500, server prints `` `root` is no one's here `` | A `:pub` endpoint reads `root` for an anonymous caller | Use `root.shared`, or tag it `:prot` |
| `<app> can't start with the data it kept` | A node type changed under kept data | Default the new field, or `--fresh` |
| `<app> can't listen on <address>: Address already in use` (on Windows, `Only one usage of each socket address ...`) | Port taken | Set `JAC_<APP>_LISTEN` |

## Where to look things up

- `neojac docs apps/server`: endpoints, replies, streams, calls at once, signing in, `@restspec`,
  `@limit`, `@schedule`, `@job`.
- `neojac docs plugins`: what carries the graph, the callers, the requests and the model, the
  place an app is built for and the plugins it provides (`--place`), and binding one in
  `jac.toml` where the app must have it.
- `neojac docs apps/data`: whose `root`, `root.shared`, `allroots()`, `jobj`, `commit()`, `--fresh`.
- `neojac docs apps/building`: commands, artifacts, several arrangements of an app in one
  artifact, deployment values, `jac.toml` for apps.
- `neojac docs graph import`: wires and edge rules.
- `neojac docs host`: native, node, cpython spaces in one app.
- `neojac docs E1212` (any code): its message and fix.
