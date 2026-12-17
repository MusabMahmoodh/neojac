---
description: neojac arch, a project's architecture drawn from its archwire.jac - its boxes, the modules and layers graph layers places, with what each says it is for, one layer or module opened, the spaces under each profile, on the terminal and as SVG, PNG, Mermaid and JSON.
keywords: arch, architecture, diagram, picture, mermaid, svg, png, architecture diagram
---
# arch

`neojac arch` draws a project's architecture, and draws it from `archwire.jac` and nothing else.
Its boxes are the modules and the [layers](../language/modules-layers.md) its `graph layers` block
places, each with what its docstring says it is for. Its [wires](../language/modules-wiring.md)
are the arrows, each with the edge rule that admits it at that level of the layers beside it. Nothing in the picture is written
down a second time anywhere, so the picture cannot say something the code does not.

```sh
neojac arch                  # print the picture on the terminal
neojac arch platform         # one layer, opened
neojac arch --svg arch.svg   # the same picture, as a file
```

Run it from anywhere inside a project. [`neojac code`](code.md) shows the same picture as a page
that follows the project as it is edited, with its code, its agents and its apps beside it. For
a project `shop` with `app.menu` and `app.view` in the `app` package, each module opens with a
docstring. Its `archwire.jac` places both modules in `screen` with one wildcard.

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph layers {
    """What the program stands on: the clock, and the machine it runs on."""
    layer platform { core.clock | core.host | core.posix; }

    """What the program shows."""
    layer screen { app.*; }

    main;
}

graph import {
    edge Core: platform --> screen | main;

    core.clock ++> app.view | main { now }
    core.clock ++> core.host { now }
    core.posix ++> core.host { posix_name }
    core.host ++> main { host_name }
}
```

`neojac arch platform` prints:

```text
platform
What the program stands on: the clock, and the machine it runs on.

     ┌─ clock ───────────────┐    ┌─ posix ──────────────────────────────────┐
     │ The time, in seconds. │    │ What a POSIX system says of the machine. │
     └─┬───────┬───────┬─────┘    └───────────────────┬──────────────────────┘
       │ Core  │ Core  │                              │
       └───┐   └───────┼─────┐                        │
           │           └─────┼───────────┐            │
           ▼                 │           ▼            ▼
┌╌ screen ╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌┐  │  ┌─ host ─────────────────────────────────────┐
╎ What the program shows. ╎  │  │ The machine's name, as its system says it. │
╎                         ╎  │  └──────────────────┬─────────────────────────┘
╎ menu · view             ╎  │                     │
└╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌┘  │                     │
                             │                     │ Core
                             ▼                     ▼
                  ┌╌ main ╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌┐
                  ╎ Where the program starts: it prints the time ╎
                  ╎ and the name of the machine.                 ╎
                  └╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌┘
```

The layer's summary is the line under its name. `neojac arch`, with no layer named, draws the
project's own boxes:

```text
shop

         ┌─ platform ─────────────────────────────────────┐
         │ What the program stands on: the clock, and the │
         │ machine it runs on.                            │
         │                                                │
         │ clock · host · posix                           │
         └─────────┬──────────────────────┬───────────────┘
                   │ Core                 │ Core
                   ▼                      ▼
┌─ screen ────────────────┐    ┌─ main ───────────────────────────────────────┐
│ What the program shows. │    │ Where the program starts: it prints the time │
│                         │    │ and the name of the machine.                 │
│ menu · view             │    └──────────────────────────────────────────────┘
└─────────────────────────┘
```

## What is drawn

| In the picture | Where it comes from |
|---|---|
| A box | A layer or an individual module, with its summary. Opening a layer shows each child layer and each directly placed module, including each wildcard match. A project without a `graph layers` block has a box for each module |
| The bar at a box's left edge and the color of its frame, in `--svg`, `--png` and [`neojac code`](code.md) | What the box is: a layer in indigo, a module in blue, a space in orange, an app in pink. A module's box is filled with blue as well, where a layer's is plain |
| A chevron at a box's right edge, in the same three | The box opens: a click in `neojac code` shows what it holds |
| A box's words | Its summary: the first paragraph of a layer's docstring, or of the docstring a module's declaration file opens with ([What a box says it is for](../language/modules-layers.md#what-a-box-says-it-is-for)). An opened layer's summary is the line under the picture's title |
| An arrow | The wires between the two boxes' modules, from the provider to the consumer |
| A dotted arrow, its head hollow on the terminal (`▽`) | An arrow whose every wire is [declared](../language/modules-wiring.md#declared-wires---) (`-->`): the consumer is a file in another language, whose own source writes the import. A solid arrow has a wire that is the import (`++>`). In `--json` the arrow's `declared` says which, and each wire's `how` |
| `a JavaScript module`, `a Python module`, `a Rust module`, `a C file`, `a C++ file`, `a C module`, `a Rust crate` in a module's box | The module is a file of the project in that language, a C module, or a crate |
| The words beside an arrow | The edge rule that admits those wires between those two boxes: a wire has [a rule at every level](../language/modules-layers.md#a-rule-at-every-level), and each picture shows its own level's. An arrow between sibling modules has no rule |
| A dashed box | Something outside what is opened: another layer, or what the project imports from outside itself |
| A purple box, in `--svg`, `--png` and `neojac code` | A library the project imports from outside itself: the runtime and standard library, npm, Python, C libraries, another project |
| A teal box, in the same three | One package of such a library, in the picture of a module that imports it |
| Lines that join into one | A box that takes from more than eight others, or provides to more than eight: their arrows share one line into it, or out of it, with a branch at each of the others |
| A box across the picture's width | A layer that provides to nearly every other, or takes from nearly every other. It names them in place of an arrow to each |

- **What a project imports from outside itself** is drawn too, by where it comes from: the runtime
  and standard library, npm, Python, C libraries. These imports are written in the modules; the
  picture is read from them.
- **`--view spaces`** draws an app project's [spaces](../apps/archwire.md): each space with its
  host, its entry and how many modules run in it, each app with what it runs and serves, and an
  arrow between two spaces for the wires that cross between them. `--profile <name>` draws them as
  that profile arranges them.

## What it takes

```text
neojac arch [<layer> | <module>] [--mermaid | --json]
neojac arch [<layer> | <module>] --svg <file> | --png <file>
neojac arch --view spaces [--profile <profile>] [<output>]
neojac arch [<layer> | <module>] --diff [--base <revision>] [<output>]
```

| Argument | The picture |
|---|---|
| none | The project's layers |
| a layer's name | That layer, opened |
| a module's name, as wires write it (`core.clock`) | That module, with everything it takes from and gives to |
| `--view spaces` | The spaces, as the unnamed `graph spaces` block arranges them |
| `--profile <name>` | The spaces, as that profile does |

| Output | What is written |
|---|---|
| none | The picture, on the terminal |
| `--svg <file>` | The same picture as an SVG. It is the same bytes each time for the same project |
| `--png <file>` | The SVG as the browser [`neojac browse`](browse.md) drives draws it. The first use fetches that browser. `--no-sandbox` starts it without its sandbox, as [`neojac browse open`](browse.md) does: a container that gives no user namespaces, or refuses the sandbox's filters, needs it |
| `--mermaid` | A Mermaid flowchart, for a README, an issue or a pull request, where GitHub draws it. Each box says its name, its summary and what it holds |
| `--steps` | The steps of the project's history, one a line, or with `--json` as data: where the branch left the main branch, each commit since, each turn of an agent, and the project as it stands when that is different |
| `--json` | What the picture is drawn from: each box and what it holds, with what its docstring says (`doc`, its summary; `body`, the rest, as Markdown; `words`, what a box shows of it), each arrow with its wires, the names each carries, the rule that admits it at each level of the layers (`levels`), and its file and line, and each rule's docstring that an arrow names (`rules`). A file's path is spelled with `/` on every platform |

The layout on the terminal, of `--svg` and of `--png` is neojac's own, and all three are one layout. Mermaid
lays its flowchart out itself, so it looks different and says the same.

`--at <revision>` draws the project as it stood at a git revision, in place of as it stands; with
`--diff`, the marks are what changed from the base up to that revision.

A tool of your own is made on these outputs and on the protocols beside them:
[building a tool on neojac](turns.md).

## What has changed: --diff

`--diff` draws the same picture with what has changed marked on it, so a change is read where it
lands. It compares the project as it stands, uncommitted work included, with a git revision: the
commit this branch left the main branch at. The main branch is the one the branch's remote names
as its own, `origin/main` in most repositories, so a branch that is pushed is still compared with
the main branch and not with its own pushed copy. `--base <revision>` names another.

| In the picture | What it says |
|---|---|
| `~ +120 −30` in a module's box, drawn in amber | A file of that module changed, by that many lines |
| `~ 3 of 12 modules, +400 −90` in a layer's box | That many of its modules changed |
| `+ new` in a box, drawn in green | A module or a layer the revision does not have |
| `− removed` in a dashed red box | One the revision has and the project no longer does |
| `+ new` beside a green arrow | An arrow the revision does not have |
| `+3 −1` beside an amber arrow | An arrow that carries three names more and one fewer |
| `− removed` beside a dashed red arrow | An arrow the revision has and the project no longer does |
| A box or an arrow left at full strength | A box that takes from a module that changed, and the arrow out of one |
| Everything else, faded | What the change does not reach |

The last line of the picture counts it: `changes since origin/main: 14 modules in 12 layers,
+1385 −983 lines in 110 files`. Every output takes `--diff`: the terminal's writes the words, `--svg`
and `--png` the colours too, `--mermaid` colours the boxes, and `--json` gives each box and arrow
its `change` and the words drawn for it (`mark`), and each arrow the names it gained and lost
(`added`, `removed`).

- A file of the project that is no module's (a test's fixture, a page of documentation) is counted
  in the last line and marks no box.
- A repository held inside the project as a git submodule is compared with the commit the revision
  pins it at.
- `--diff` is refused outside a git repository, and for a `--base` git does not know.

## The whole project is checked

`neojac arch` reads **every** file under `archwire.jac`, whether or not any program loads it,
and every target's files, as [every command does](../language/modules-wiring.md#what-a-command-judges).
So before it draws, it has held the whole project to the wiring's rules:

- a wired name its module never spells, on any target (E1146);
- an import of a project module written where a wire belongs (E1144);
- a module placed nowhere (E2201), and a docstring whose summary is too long (E2373);
- a layer or a Jac module with no docstring (E2376, E2377), and a picture that would not
  read as one: a layer of one box (E2378), a layer that is the project's only box (E2379), a
  level of more than 10 boxes (E2380), a layer nested deeper than the project's size needs
  (E2381), and cycles between boxes at one level (E2204). The cycle check counts the files
  of one C++ module together, including its ported Jac files.
- an import from outside the project with no rule, where `jac.toml` asks one for each (E2211);
- an edge rule, or a part of one, that nothing uses (E2205, E2206, E2207), an import in a module's
  text included.

What it reads, and what every command reads with it:

- **Every file under the archwire in a language whose imports are wires is a module**: `.jac`,
  `.py`, the JavaScript and TypeScript extensions, and the files of a crate or a C module whose
  table `jac.toml` holds. What is
  [not the project's source](projects.md#what-is-not-the-projects-source) is left out. A Jac
  module the program does not load is read for the imports it writes and the names it uses; a
  file in another language is read by its own engine
  ([Declared wires](../language/modules-wiring.md#declared-wires---)).
- **A module no program loads is read, not compiled.** Its imports and the names it spells are
  held to the wires. Its types, and a wired name its provider does not declare (E1145 between two
  Jac modules), are reported by a command on a program that loads it.
- **The judgment is made once.** It is of the project, not of a program, so it is recorded, and
  stands until something of the wiring changes: an import, a wired name, a file added or removed,
  `archwire.jac` itself. A change to a function's body judges nothing again
  ([The archwire's record](store.md#the-archwires-record)).
- **A dependency's archwire is its own project's.** A [library](packages.md#jac-packages) and a
  [plugin](../apps/plugins.md) are projects with an `archwire.jac` of their own, judged whole by
  the commands run on them. A program that loads their modules holds those modules to it and does
  not judge the rest again. The runtime's and the standard library's are neojac's.

**A project whose wiring has errors is refused.** `neojac arch` prints them, draws and writes
nothing and exits with 1: a picture it gives is of a project that checks. `--diagnostics json`
prints them as records. [`neojac code`](code.md) opens such a project, with each error drawn where
it is.

`neojac arch` needs an `archwire.jac`, in the directory it is run in or above it, and says so
where there is none. [`neojac code`](code.md#what-it-opens) opens a directory that has none.

## For editors

- **`neojac query arch <file>[:<line>]`** prints the JSON of the picture a document is in: a
  module's file gives its module, the line of a `layer` in `archwire.jac` that layer, and anywhere
  else in `archwire.jac` the project.
- **The language server** answers the request `neojac/architecture` the same way, with the text
  the editor holds, saved or not. See [The language server](lsp.md#architecture).

## What the picture does not show

- **The order things run in.** A module that reads what another recorded depends on it, and
  imports nothing from it. Wires are who may name whom, and that is all the picture says.
- **Plans.** A box for something not built has no source to be drawn from.
- **Imports that files in another language write**: a space's `.py`, `.js` and `.ts` files. A
  wire's consumer is a Jac or C module.
