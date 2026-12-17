---
name: starting-a-project
description: Use when creating a new Jac project or adding structure to a loose .jac file: neojac create, which makes a git repository with jac.toml, archwire.jac and a first commit, then modules with impl and test annexes, the lint rules every project keeps, that checks, builds, tests and formats with neojac.
---
# Starting a neojac project

## When to use this

Use it to start a project from nothing, or to turn one `.jac` file into a project that has tests and settings. It assumes `writing-jac`. A project whose code runs in several places (a server and a browser, a CPython space) declares its spaces in the same `archwire.jac`: continue in `building-an-app` once the layout below is in place. Python packages are `using-python-packages`.

## Before you start

```sh
neojac docs toolchain/projects     # neojac create, what makes a project, the layout, what neojac writes
neojac docs reference/jac-toml     # every key of jac.toml
neojac docs toolchain/git          # neojac git: the git neojac carries, and what it has of git's commands
```

**Every project is a git repository, from its first file.** `neojac create` makes the project one, with its first commit. neojac carries git, as `neojac git`, so there is nothing to install and nothing to check for: do not look for a `git` on the machine, and do not skip the repository because there is none. A project in none is warned of it by every command (W2083).

## Steps

### 1. Make the project: neojac create

```sh
neojac create shelf
cd shelf
```

It makes the directory, the smallest project that builds and runs, and a repository whose first commit is those files. The project is named for the directory, and its app is run by that name, so the name is letters, digits and `_`.

- **`create` refuses when git has no name and email for you** and there is no terminal to ask at, with nothing made. It says the two commands that set them. Ask your user for the name and the email, never invent them, run the two commands, then run `create` again:

  ```sh
  neojac git config --global user.name "<their name>"
  neojac git config --global user.email "<their email>"
  ```

- **In a directory that is in a repository already** (`neojac git rev-parse --show-toplevel` prints one), `create` writes the files and makes no second repository and no commit: the project is part of that repository, which has them to commit.
- **A directory that holds source already is refused.** To turn loose `.jac` files into a project, write the two files below by hand beside them, name each module in `graph layers`, open each with its docstring (step 2), and run `neojac git init -b main` there if the directory is in no repository. A repository with manifests of other ecosystems is `adopting-a-repository`.

The directory that holds `jac.toml` is the project's root: neojac reads its settings there, imports stop climbing there, and neojac keeps what it makes in `.jac/` there. It is the repository's root too.

`jac.toml`, as `create` wrote it:

```toml
[project]
name = "shelf"
```

- `[project]` names the project.
- Every project keeps the `"clean"` lint rules, and that is intended (`writing-jac`, step 2). `neojac check`, `build`, `run` and `test` all report them, so a comment stops a build.
- `[test] directories` is where `neojac test` looks when it is given no paths. Without it, that is the root.

### 2. Write a module as declarations, with its impl annex

A module reads as its declarations, opening with its docstring (`writing-jac`, step 2). Its bodies are in its impl annex, `impl/<module>.impl.jac`. The impl annex is part of the module: it sees the module's imports and names without importing them.

`store.jac`:

<!-- example: not checked: one module of a project; its bodies are in impl/store.impl.jac -->
```jac
"""A shelf of items and their counts."""

obj Shelf {
    has counts: dict[str, int] = {};
    def add(name: str, n: int = 1);
    def count(name: str) -> int;
    def ranked -> list[str];
}
```

`impl/store.impl.jac`, each impl restating its declaration's signature exactly:

<!-- example: not checked: the impl annex of store.jac above -->
```jac
impl Shelf.add(name: str, n: int = 1) {
    self.counts[name] = self.counts.get(name, 0) + n;
}

impl Shelf.count(name: str) -> int {
    return self.counts.get(name, 0);
}

impl Shelf.ranked -> list[str] {
    return sorted(self.counts.keys(), key=lambda (k: str) -> int { -self.counts[k] });
}
```

If you write the impls in the module first, `neojac fmt --fix .` moves them into `impl/`.

### 3. Write the tests in a test annex

`store.test.jac` beside the module, or `test/store.test.jac`. It sees the module's names without importing them, and a build leaves it out. Of the project's other modules it sees only what `archwire.jac` wires into its module (step 4). A name only the tests use goes in an `include` wire, which the module need not use itself (no E1146): `include store ++> main { reset }`.

<!-- example: not checked: the test annex of store.jac above -->
```jac
test "an empty shelf counts nothing" {
    assert Shelf().count("pen") == 0;
}

test "adds accumulate" {
    s = Shelf();
    s.add("pen");
    s.add("pen", 2);
    assert s.count("pen") == 3;
}
```

### 4. Wire the modules

A module of a project writes no import of another module of the project: `archwire.jac` holds each as a wire. Imports of anything else (`import os;`, a Python or npm package) stay in the module.

`main.jac`, the program's entry, which `create` wrote to print a line, uses `store`'s `Shelf` as if it were its own. Its main code goes in `with entry:__main__` (`writing-jac`, rule 2).

<!-- example: not checked: a module of the project above, wired `Shelf` by its archwire.jac -->
```jac
"""Where shelf starts: it stocks a shelf and prints its items, most stocked first."""

with entry:__main__ {
    s = Shelf();
    s.add("pen", 3);
    s.add("ink");
    print(s.ranked(), s.count("pen"));
}
```

`archwire.jac`, at the root, places every module, declares the program as an app, and states each import as a wire. `create` placed `main` at the top of `graph layers`, and wrote its space and app. Add `store` beside `main`, and the wire:

<!-- example: not checked: a graph layers block is valid only in a file named archwire.jac, beside the modules it groups -->
```jac
graph layers {
    main | store;
}

graph spaces {
    space shelf: native { entry main; }

    app shelf { run shelf; }
}

graph import {
    store ++> main { Shelf }
}
```

`neojac run shelf` prints `['pen', 'ink'] 3`.

- **A wire is `provider ++> consumer { names }`, and it lists every name the consumer spells of the provider**: functions, `obj`, `node` and `edge` types, enums and `glob`s, including an edge written only inside `+>:E:+>` or `[->:E:->]` and a type written only in an annotation. A type the consumer only gets back from a call, never writing its name, is not listed (E1146).
- **One wire per provider and consumer.** Add a name to it in the change that first spells it, and take it out when the last use goes. Consumers that each spell all of the same names share a wire, `store ++> main | report { Shelf }`; different names, `core ++> [main { now }, view { Tick }]`.
- **Unsure of a wire?** Write the import as in a loose file: E1144 rejects it and prints the exact wire. Paste the wire, delete the import.
- A subdirectory is a dotted path: `lib/money.jac` is `lib.money`, as in `lib.money ++> main { Price }`.
- **A project is built by its apps.** The space `shelf` is the program `main.jac` starts, and the app `shelf` runs it: `neojac build` and `neojac run` take the app's name, never the module's path (E5153), and a project that declares no app has nothing to build (E5152). `neojac build shelf -o shelf --release` writes the program where `-o` says.

**Layers.** `graph layers` places every module once (E2201, E2202). A project of four modules or fewer lists them at the top, as above, and has no layer (E2381). Up to ten modules may stand at the top; more need layers (E2380). A layer holds two to ten boxes. Count each child layer once and each matching module once, including those placed by `pkg.*`. Open the layer with a docstring whose summary is at most 120 characters. Projects of 5 to 16 modules can have layers only at the top (`neojac docs layer`).

<!-- example: not checked: a graph layers block is valid only in a file named archwire.jac, beside the modules it groups -->
```jac
graph layers {
    """What the program keeps: teams and people."""
    layer data { data.team | data.person; }

    """What the program prints."""
    layer ui { ui.show | ui.head; }

    main;
}

graph import {
    edge Data: data --> ui | main;
    edge Ui: ui --> main;

    data.person ++> data.team | main { Person }
    data.team ++> ui.show | main { Team, Member }
    ui.show ++> main { show }
    ui.head ++> main { heading }
}
```

- A wire between sibling modules needs no rule (a rule there is E2375). A wire into or out of a layer needs an `edge` rule from the box it leaves to the box it enters, and one rule names all of a box's targets: `edge Data: data --> ui | main;`. Write the rule with its first wire: a rule no wire uses is E2205.
- Keep dependencies between boxes at one level acyclic (E2204). Move shared code into a module below both consumers. Files of one C++ module may refer to each other. Keep their wires and check which module owns each file in the build tables.

| Error | Means | Fix |
|---|---|---|
| E2346 | The consumer spells a name of a module whose wire does not list it | Add the name to the wire the message gives |
| E1146 | A wire lists a name its consumer never spells | Remove the name from that consumer's wire; a name only its tests use goes in an `include` wire (step 3) |
| E2098 | `graph layers` names a module that has no file | Write the module, or take its name out |
| E1144 | A module imports another module of the project | Add the wire the message gives to `archwire.jac`; delete the import |
| E2201 | A module, or a `.py` or `.js` file, that `graph layers` places nowhere | Name it in a layer, or at the top of `graph layers`, or list what is not source under `[project] exclude` |
| E2204 | Two boxes of a level take from each other | Move what both need to a module below both |
| E2205 | An edge rule no wire uses | Remove it, or write it with the wire that needs it |
| E2375 | An edge rule between two modules | Remove it: the wire says it |
| E2381, E2379 | A layer in a project of four boxes or fewer | List what it holds at the top of `graph layers` |

### 5. What is ignored

`.gitignore`, as `create` wrote it:

```text
.jac/
dist/
```

`.jac/` holds what neojac makes as it works, and `dist/` apps' artifacts. Both are made again by the commands; never commit them. Commit `jac.lock` if one appears.

### 6. Commit it

`create` made the first commit. Once the checks below pass, record the work on top of it. Every later change is a commit too: small, and with a message that says why, since the source carries no comments to say it.

```sh
neojac git add -A
neojac git status --short             # what the commit will hold: no .jac/, no dist/
neojac git commit -m "A store, its tests and the app that ranks it"
```

`neojac git` is git's command line with git's options and output, so what you know of git holds.

## What a correct result looks like

Run from the root:

```sh
neojac check main.jac                 # quiet, status 0: main and what it imports, with the lint rules
neojac check store.jac                # quiet: store's own tests are checked here, not from main
neojac run shelf                      # build the app shelf, then run it
neojac test                           # every module with tests under [test] directories
neojac fmt --check .                  # quiet, status 0
neojac git status --short             # after step 6: nothing, the work tree is committed
```

## Mistakes to expect

| Symptom | Cause | Fix |
|---|---|---|
| E2087 | A declaration with no body: the annex is missing or misnamed | `impl/<module>.impl.jac`, named after the module |
| W3010 | An impl's signature differs from its declaration's | Copy the declaration's signature |
| E2016, E2017 | An impl for a body written inline, or a second impl | One body per declaration |
| W3055 `[separate-impls]`, W3056 `[impls-in-annex]` | A body written in its declaration, an impl in the module, or an annex beside it | `neojac fmt --fix .` |
| W3050 `[strip-comments]`, W3051 `[strip-docstrings]` | A comment, or a docstring other than the one a module's file opens with | Say what it said in the commit message (`writing-jac`, step 2), and run `neojac fmt --fix .` |
| E2231 | The project has no `archwire.jac` | Write it at the root (step 4) |
| `create: a project's first commit says who made it, and git has no name and email for you` | git has no `user.name` or `user.email`, and `create` had no terminal to ask at | Ask your user for them, run the two `neojac git config --global` commands it names, and run `create` again (step 1) |
| `create: <directory> holds source files` | `create` makes a project where there is none | Write `jac.toml` and `archwire.jac` by hand there (step 1), or `adopting-a-repository` |
| `warning[W2083]` at `jac.toml` on every command | A project written by hand is in no git repository | `neojac git init -b main` at the root (step 1) |
| `git: command not found` | A script or a habit calls `git`, and the machine has none | `neojac git <the same arguments>`: neojac carries it |
| `.jac/` or `dist/` in `neojac git status` | A project written by hand does not ignore them | The two lines of `.gitignore` (step 5) |
| E2373 | A module's, a layer's or an edge rule's docstring opens with a paragraph of more than 120 characters | Say what it is for in a shorter first paragraph, and put the rest after a blank line |
| E2377 | A module's file does not open with a docstring | Open it with one that says what the module owns (step 2) |
| W1100 | An import names no module | Check the name, and that the file is under the root |
| `no tests found`, status 5 | Nothing under the paths has a `test` block | Check `[test] directories` (`testing-and-formatting`) |
| A test annex's error not reported by `check main.jac` | Only the main module's tests are checked | `neojac check store.jac` or `neojac test` |

## Where to look things up

| Question | Command |
|---|---|
| `neojac create`, project layout, annexes, variants, `.jac/` | `neojac docs toolchain/projects` |
| The git neojac carries: its commands, what it refuses, signing in to a server | `neojac docs toolchain/git` |
| Every `jac.toml` key | `neojac docs reference/jac-toml` |
| Wires | `neojac docs language/modules-wiring` |
| Layers and the shape of a project | `neojac docs layer` |
| Spaces and apps (`archwire.jac`) | `neojac docs apps/index` |
