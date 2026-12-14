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

**Every project is a git repository, from its first file.** `neojac create` makes the project one, with its first commit. neojac carries git, as `neojac git`, so there is nothing to install and nothing to check for: do not look for a `git` on the machine, and do not skip the repository because there is none. neojac's own commands read the repository (`neojac arch --diff`, a session's checkpoints and Undo, `neojac precommit`), and a project in none is warned of it by every command (W2083).

## Steps

**Never write `human_mode = true`.** If a `jac.toml` you find or extend already says it under
`[project]`, switch the project over before anything else:

1. Remove `human_mode`, and the `[check.lint]` `ignore` and `exclude` it allowed.
2. Run `neojac fmt --fix .` at the project's root.
3. Run `neojac check` on the project's programs, and fix by hand what it still reports.

From then on the project keeps the rules every project keeps.

### 1. Make the project: neojac create

```sh
neojac create shelf
cd shelf
```

```text
wrote jac.toml, archwire.jac, main.jac and .gitignore in shelf
made it a git repository, with its first commit: 3f2a1bc Start shelf
`neojac run shelf` runs it, from shelf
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

- `[project]` names the project. Its `exclude` lists what in the tree is not the project's source (`neojac docs toolchain/projects`).
- Every project keeps the `"clean"` lint rules, and that is intended: the style rules, every body in an `impl` in `impl/`, no comment, and no docstring but the one a module's file opens with to say what it is for. `neojac check`, `build`, `run` and `test` all report them, so a comment stops a build. `neojac fmt --fix` rewrites the code to them.
- `[check.lint] select` only adds rules, the two in no group: `select = ["no-print"]`. Naming a rule the project keeps already (`"style"`, `"clean"`) is E3058.
- Never write `human_mode = true`. It states that a person writes the project by hand, and only that person makes the statement; it is what makes `[check.lint] ignore` and `exclude` legal (E3059 without it). Never mark a project `kind = "fixtures"` to get out of the rules either: that is for a compiler's test programs.
- `[test] directories` is where `neojac test` looks when it is given no paths. Without it, that is the root.
- Add `[fmt] exclude = ["gen/*"]` for generated code or programs meant not to compile.
- `[fmt] notes = true` keeps what comments and docstrings said in notes annexes (step 2). Without it, the default, `neojac fmt --fix` deletes them.

### 2. Write a module as declarations, with its impl annex

A module reads as its declarations, with no comment, and one docstring: the one its file opens with, before anything else, which says what the module owns. Every Jac module of a project has it (E2377). Its first paragraph, 120 characters at most (E2373), is what the module's box shows in `neojac arch`; after a blank line, more may follow, as Markdown. Its bodies are in its impl annex, `impl/<module>.impl.jac`. The impl annex is part of the module: it sees the module's imports and names without importing them.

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

What any other docstring or a comment would have said never goes in the source. Where it goes depends on the project's `jac.toml`:

- **With no `[fmt] notes`, the default:** why the code is as it is goes in the commit message, and what a reader must know in the project's README or docs. `neojac fmt --fix .` deletes a comment or a docstring written in the source, but the module's own.
- **Where `[fmt]` says `notes = true`:** in the module's notes annex, `notes/<module>.md`, under a heading for each declaration in dotted form (`## Shelf.add` for a method, `## Shelf.counts` for a field), the module's own notes under the title line, `# store`. `neojac fmt --fix .` moves there what a comment or a docstring written in the source said, adding to what is there. Nothing in the compiler reads the notes annex: it is for the people and agents who read the project.

`notes/store.md`, in a project that says `notes = true`:

```text
# store

## Shelf.add

Add `n` of `name`.

## Shelf.count

How many of `name` there are.

## Shelf.ranked

Every name, most stocked first.
```

### 3. Write the tests in a test annex

`store.test.jac` beside the module, or `test/store.test.jac`. It sees the module's names without importing them, and a build leaves it out.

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

### 4. Write the main module, and wire it to what it uses

`main.jac`, the program's entry, which `create` wrote to print a line, with its docstring. It writes no import of `store`: a project's modules take their imports of each other from the project's `archwire.jac`.

<!-- example: not checked: a module of the project above, wired `Shelf` by its archwire.jac -->
```jac
"""Where shelf starts: it stocks a shelf and prints its items, most stocked first."""

with entry {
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

- Every project has one, and every command holds the whole project to it: a module `graph layers` places nowhere is E2201, and an import of a project module written in a module is E1144, which gives the wire to add.
- A subdirectory is a dotted path: `lib/money.jac` is `lib.money`, as in `lib.money ++> main { Price }`.
- Imports of anything else stay in the module: `import os;`, a Python or npm package.
- **A project is built by its apps.** The space `shelf` is the program `main.jac` starts, and the app `shelf` runs it: `neojac build` and `neojac run` take the app's name, never the module's path (E5153), and a project that declares no app has nothing to build (E5152). `neojac build shelf -o shelf --release` writes the program where `-o` says.
- `graph layers` places each module as a box: by its name (`main | store;`), or as one of a layer's own modules (`lib.*;` inside a layer, which holds a package's as one box). A wire into or out of a layer needs an edge rule (E2099 gives it); a wire between two modules placed by name needs none (`neojac docs layer`).
- Keep the shape every project is held to. A project of four boxes or fewer has no layer: list its modules at the top of `graph layers`, as above. A layer holds two boxes or more, a level ten at most, and every layer opens with a docstring that says what it owns. Layers go no deeper than the project's size needs: a project of 5 to 16 boxes has layers at the top only. An edge rule may open with a docstring too.
- `neojac arch` draws the project from it.

### 5. What is ignored

`.gitignore`, as `create` wrote it:

```text
.jac/
dist/
```

`.jac/` holds build records, what of neojac's store the builds hold (`.jac/roots/`), each neojac's state and app work (`.jac/build/<builder>/`), the test runners in `.jac/test/<platform>/`, and the Python environment; `dist/` holds apps' artifacts. Both are made again by the commands. Compiled code lives in neojac's store, outside the project (`neojac docs toolchain/store`). Commit `jac.lock` if one appears.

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

```text
['pen', 'ink'] 3
neojac test: 1 module with tests, 1 to build, on macos-aarch64
store.jac: 2 passed

2 passed; 1 of 1 module passed in 0.53s
```

## Mistakes to expect

| Symptom | Cause | Fix |
|---|---|---|
| E2087 | A declaration with no body: the annex is missing or misnamed | `impl/<module>.impl.jac`, named after the module |
| W3010 | An impl's signature differs from its declaration's | Copy the declaration's signature |
| E2016, E2017 | An impl for a body written inline, or a second impl | One body per declaration |
| W3055 `[separate-impls]`, W3056 `[impls-in-annex]` | A body written in its declaration, an impl in the module, or an annex beside it | `neojac fmt --fix .` |
| W3050 `[strip-comments]`, W3051 `[strip-docstrings]` | A comment, or a docstring other than the one a module's file opens with | Say what it said in the commit message or the docs, and run `neojac fmt --fix .`, which deletes it; where `[fmt]` says `notes = true`, the fix moves it into `notes/<module>.md` instead |
| E3058 | `[check.lint] select` names a rule the project keeps already | Remove it: `select` adds only `no-print` and `too-many-params` |
| E3059 | `[check.lint]` has `ignore` or `exclude` | Remove the key and keep the rules: `human_mode` is not yours to write. Where the project says it, switch it over as the top of Steps says |
| E2231 | The project has no `archwire.jac` | Write it at the root (step 4) |
| `create: a project's first commit says who made it, and git has no name and email for you` | git has no `user.name` or `user.email`, and `create` had no terminal to ask at | Ask your user for them, run the two `neojac git config --global` commands it names, and run `create` again (step 1) |
| `create: <directory> holds source files` | `create` makes a project where there is none | Write `jac.toml` and `archwire.jac` by hand there (step 1), or `adopting-a-repository` |
| `warning[W2083]` at `jac.toml` on every command | A project written by hand is in no git repository | `neojac git init -b main` at the root (step 1) |
| `git: command not found` | A script or a habit calls `git`, and the machine has none | `neojac git <the same arguments>`: neojac carries it |
| `.jac/` or `dist/` in `neojac git status` | A project written by hand does not ignore them | The two lines of `.gitignore` (step 5) |
| E1144 | A module imports another module of the project | Delete the import and add the wire the message gives to `archwire.jac` |
| E2201 | A module, or a `.py` or `.js` file, that `graph layers` places nowhere | Name it in a layer, or by its name at the top of `graph layers`, or list what is not source under `[project] exclude` |
| E2373 | A module's, a layer's or an edge rule's docstring opens with a paragraph of more than 120 characters | Say what it is for in a shorter first paragraph, and put the rest after a blank line |
| E2377 | A module's file does not open with a docstring | Open it with one that says what the module owns (step 2) |
| E2381, E2379 | A layer in a project of four boxes or fewer | Write what it holds at the top of `graph layers` (step 4) |
| E1146 | A wire brings a name its module never uses | Remove the name from the wire |
| W1100 | An import names no module | Check the name, and that the file is under the root |
| `no tests found`, status 5 | Nothing under the paths has a `test` block | Check `[test] directories`, or name the module |
| A setting seems ignored | It is in a `jac.toml` that is not the root's | One `jac.toml`, at the top |
| A test annex's error not reported by `check main.jac` | Only the main module's tests are checked | `neojac check store.jac` or `neojac test` |

## Where to look things up

| Question | Command |
|---|---|
| `neojac create`, project layout, annexes, variants, `.jac/` | `neojac docs toolchain/projects` |
| The git neojac carries: its commands, what it refuses, signing in to a server | `neojac docs toolchain/git` |
| Every `jac.toml` key | `neojac docs reference/jac-toml` |
| Impl blocks and annex file names | `neojac docs language/impl` |
| Imports, packages, how a module is found | `neojac docs language/modules` |
| The lint rules, what `select` adds, `human_mode`, the notes annex | `neojac docs toolchain/lint` |
| `[fmt] notes` | `neojac docs fmt.notes` |
| Tests and `neojac test` | `neojac docs language/tests`, `neojac docs toolchain/test` |
| Layers and wires (`archwire.jac`) | `neojac docs language/modules-wiring` |
| Spaces and apps (`archwire.jac`) | `neojac docs apps/index` |
