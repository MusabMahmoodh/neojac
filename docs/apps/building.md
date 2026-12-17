---
description: Building and running a project's apps - neojac build and neojac run for apps, neojac dev for working on one, what each app's artifact in dist/ holds, one artifact that holds several arrangements of an app, stopping a running app, rebuilds that skip what did not change, and the deployment values baked into an artifact with the environment variables that override them.
keywords: artifact, artifacts, deployment values, bundle-read.json, .jac/build, stopping an app, SIGTERM, SIGINT, neojac dev, dev server, watch, rebuild on save, --listen, JAC_DEV_LISTEN, JAC_DEV_PAGE, JAC_DEV_SERVED, arrangement, arrangements, JAC_<APP>_ARRANGEMENT
---
# Building apps

`neojac build` and `neojac run`, given app names instead of a main module, build the apps a
project's `archwire.jac` declares ([the archwire](archwire.md), `neojac docs graph spaces`). Each
app becomes one **artifact** in `dist/`, which needs nothing installed where it runs: not neojac,
not Python, not Node.

`examples/jaclang_org` in neojac's repository is a complete project of this kind: a web app with a
React site, Preact and Solid demos and a wasm game, a desktop app, a phone app and a command-line
app, built from one archwire.

## Commands

Run them from the project's root, the directory with `archwire.jac`:

```sh
neojac build                       # every app of the archwire
neojac build web cli               # those apps
neojac build web --profile fleet   # an app as a profile arranges it
neojac run web                     # build the app, then run it
neojac run cli -- docs status      # pass the app its own arguments
neojac run web --fresh             # run it with no data
neojac dev web                     # build it, run it, and rebuild as you edit
neojac build web --place ../cloud  # an app for another place than this machine
neojac build cli -o cli --release  # an app's program, as a program's build takes its options
neojac build game --under /play/7/ # an app of pages, for the path another program serves it under
```

| Command | Does |
|---|---|
| `neojac build [<app>...] [--profile <profile>] [--place <directory>] [--under <path>] [<option>...]` | Builds the apps named, or every app, and prints each artifact's path |
| `neojac run <app> [--fresh] [--profile <profile>] [--place <directory>] [<option>...] [-- <argument>...]` | Builds one app as `build` does, then runs it in its own place with the arguments after `--`; the status it ends with is the app's |
| `neojac dev <app> [--listen <address \| port>] [--fresh] [--profile <profile>] [--place <directory>] [-- <argument>...]` | Builds one app, starts it, and from then on builds again what each edit reaches ([below](#working-on-an-app)) |
| `neojac check [<app>...] [--profile <profile>] [--place <directory>]` | Checks the apps named, or every app and every space no app holds: each program an app is, on its host, as its build compiles it ([check](../toolchain/check.md#checking-a-project)) |
| `neojac check [<app>] --space <space>` | Checks one space's modules on its host: the app's program of it, with the app's plan, or the space alone |
| `neojac emit-js <space> -o <dir> [--app <app>]` | Writes a JavaScript space's compiled modules (browser, node, hermes); with `--app`, as that app's build writes them, with its plan |
| `neojac emit-py <space> -o <dir> [--app <app>]` | Writes a cpython space's compiled code and, in `<dir>/py/`, its Python source; with `--app`, with `stdjac.app` as its main module when it serves |

`--profile` and `--fresh` are on [the archwire](archwire.md#profiles) and
[An app's data](data.md#a-fresh-start), and `--place`, the place an app is built for and the
plugins it provides, on [Plugins](plugins.md#the-place-a-program-is-built-for). An app whose `jac.toml` lists `profiles` is built, with no
`--profile`, as one artifact that holds them all
([below](#several-arrangements-in-one-artifact)). An app that cannot be built is reported after
the others have been built, and the build exits with status 1.

| Mistake | What neojac says |
|---|---|
| No `archwire.jac` in the directory | `` `neojac build` builds the apps of the project in this directory, and there is no archwire.jac here `` |
| An app the archwire does not declare | `this project has no app 'nope': its apps are web, desk` |
| `neojac build` in a project that declares no app | E5152 |
| A module of the project named by its path (`neojac build main.jac -o main`) | E5153: a project is built by its apps |
| `neojac run` with no app, or with two | `it needs the app to run`; `it runs one app, and was given 2: what an app is given goes after --` |
| `neojac dev` with no app, or with two | `it needs the app to work on`; `it works on one app, and was given 2: what an app is given goes after --` |
| `--` after `neojac build` | `` `--` begins an app's arguments, which `neojac run` passes `` |
| A profile the archwire does not declare | E1274 |

**A project is built by its apps, and by nothing else.** The program a main module starts is an
app like any other, a native space whose `entry` is the module and an app that runs it:

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph spaces {
    space cli: native { entry main; }

    app cli { run cli; }
}
```

A project with no app is refused (E5152), and so is one of its modules named by its path (E5153):
[build](../toolchain/build.md#a-module-of-a-project) says where a file is still built by its path.

## An app's program takes a program's options

The app's program, its native spaces, is built as [`neojac build`](../toolchain/build.md#options)
builds a program, and takes its options:

| Option | For an app |
|---|---|
| `-o <out>` | Where the artifact is written instead of `dist/`: a file, or a directory where the app's [artifact](#artifacts) is one; a desktop app's package, setup program or disk image. One app's, read from the directory the command is run in |
| `--release` | Inline more across the program's modules |
| `--target <platform>` | Build the program for another platform, into `dist/<app>-<platform>`; a desktop app, what that platform installs, which for macOS is built on a Mac ([Installing a desktop app](installing.md)) |
| `--cpu`, `--memory`, `--gui`, `--monitor` | As a program's build takes them |
| `--emit-ir <file>` | Also write the program's LLVM IR. One app's |
| `--explain` | Say what each program of the app the build made, what it took from the store, and why: a block for each, headed `build <program> <out>`, after the paths of what it built ([The store](../toolchain/store.md#a-projects-and-an-apps-report)) |
| `--program` | Build a [desktop app](hosts.md#desktop-apps) as its program, the artifact an app with no window has, and nothing its platform installs. With `-o`, the program is written there |
| `--with-program <file>` | Build what a desktop app's platform installs with that file as its program: one `--program` made, and what was done to it since ([A build given its program and its version](installing.md#a-build-given-its-program-and-its-version)) |
| `--app-version <version>` | The version of what a desktop app's platform installs, in place of `jac.toml`'s |

`neojac run <app>` takes those a program's run takes: `-o`, `--release`, `--cpu`, `--gui`,
`--monitor` and `--memory`. `--lib` and `--c-archive` make a library of one module, and are no
app's.

- **An app builds for the machine neojac runs on unless `--target` names another.** One that
  carries what is this machine's is refused for another (E5090): an app that is a Node or a
  Python program, one that runs a node or cpython space in its process, and one whose program
  uses Python or npm packages.
- **`-o` never replaces what it did not write as the same kind:** a directory where the artifact
  is a file, or a file where it is a directory, is refused, and nothing is removed.
- **A package takes none of them:** `neojac build <package> --release` is refused.

## What a build does

For each app, from its archwire:

1. Compiles each JavaScript space it runs or serves (browser, node, hermes) to ES modules, and
   each cpython space to CPython code objects. Each is checked as its own program on its host.
2. Builds each wasm space it serves for `wasm32-wasi`, and puts the module beside the pages that
   call it.
3. Runs each browser or hermes space's bundler ([UI plugins and bundlers](ui-bindings.md)).
4. Compiles the app's program: its native spaces with neojac's app runtime, `stdjac`, which starts
   it. No server code is generated; the runtime reads what the app is from the **plan** the build
   bakes into the program (below). Before it, it compiles the browser spaces of each library the
   program loads, stdjac's sign-in pages among them, and the program holds their files
   ([A package's browser spaces](archwire.md#a-packages-browser-spaces)).
5. Assembles the artifact in `dist/`. A desktop app's program is assembled in
   `.jac/build/<app>/app-<platform>/`, and what its platform installs is made of it in `dist/`
   ([Installing a desktop app](installing.md)).

The work in between is the neojac's that builds the app, in `.jac/build/<builder>/<app>/` in the
project ([What neojac writes](../toolchain/projects.md#what-neojac-writes)), and a JavaScript
space's in its npm tree's, `.jac/build/<builder>/<app>/<space>/` in the tree's directory; compiled
modules are in neojac's [store](../toolchain/store.md), shared by every project. What the build
gives you stays in `.jac/build/<app>/`: a desktop app's program, `calls.json` and `openapi.json`,
whichever neojac built it.

### What of an app can be called

A build writes `.jac/build/<app>/calls.json`: every function and walker of the app that a caller
may call, as the compiler decided it ([Crossings](crossings.md)).

```json
{
  "version": 1,
  "app": "web",
  "calls": [
    {
      "space": "api",
      "module": "svc",
      "name": "add",
      "kind": "function",
      "access": "pub",
      "by": "http",
      "path": "/__jac/call/api/svc/add",
      "stream": false,
      "takes": [
        {"name": "a", "type": "int", "required": true, "schema": {"type": "integer"}},
        {"name": "b", "type": "int", "required": true, "schema": {"type": "integer"}}
      ],
      "gives": {"type": "int", "schema": {"type": "integer"}},
      "file": "svc.jac",
      "line": 5
    }
  ],
  "defs": {}
}
```

| Key | Is |
|---|---|
| `kind` | `function`, or `walker`, whose `takes` are its fields |
| `access` | `pub`, `prot`, or empty for one only the project's own programs call |
| `by` | `http` for an endpoint, with its `path`; `wasm` for a wasm space's function, which a page calls in itself |
| `takes` | Each parameter: its `type` as Jac writes it, whether a caller must give it, and its `schema` |
| `gives` | What it returns, the same way; a `stream`'s is what each event carries. Left out where it returns nothing |
| `schema` | A JSON Schema of the value as it is sent ([Serving a space](server.md#arguments)): an enum is its members' names, `bytes` a string of hexadecimal digits, an object a `$ref` into `defs` |
| `kinds` | Of a wasm function: how each value crosses to JavaScript, a letter for each parameter, `>`, and one for what it gives. `b` is a 64-bit int, `n` a float or a narrower int |
| `file`, `line` | Where it is declared |

`openapi.json` beside it is the calls over HTTP as an OpenAPI 3.1 document, for a tool that reads
one: each call a `POST` of its `args` (a walker's `fields`), with the `Authorization` of a session
where the call needs one and `x-jac-key` where it is the project's own.

## Artifacts

| The app | Its artifact |
|---|---|
| Native spaces and the pages they serve | `dist/<app>-<platform>`: one program, with every page it serves inside it |
| A window: a [desktop app](hosts.md#desktop-apps) | What its platform installs: `dist/<app>-<platform>.deb` on Linux, `dist/<app>-<platform>-setup.exe` on Windows, `dist/<app>-<platform>.dmg` on macOS ([Installing a desktop app](installing.md)). Its program, with every page it shows inside it, is in `.jac/build/<app>/app-<platform>/`, where `neojac run` and `neojac dev` run it. `neojac build <app> --program` writes the program as the artifact, as the rows of an app with no window say, and no installable |
| Native spaces that run a cpython or node space, or use npm or Python packages, or load shared libraries | `dist/<app>-<platform>/`: the program `<app>` and what it reads, beside it |
| One node space | `dist/<app>/`: the launcher `<app>`, and in `@app/` its modules, Node and the project's npm packages |
| One cpython space | `dist/<app>/`: the launcher `<app>`, and in `@app/` its code with the pages it serves, CPython and its home |
| One hermes space | `dist/<app>/`: the phone app's bundles, as Expo exported them |

`<platform>` is the machine's: `macos-aarch64`, `linux-x86_64` and so on. A program's directory
holds, as its app needs:

| Path | Holds |
|---|---|
| `<app>` | The program |
| `libgeom.dylib`, `libhalf.so` | Each shared library the program loads from beside itself: a C module built `shared`, and a library of the project's own that an import names (built with `neojac cc`) |
| `libneojac-python.so`, `libneojac-node.so` | CPython and Node, each the one library neojac carries of it, for an app that uses Python or npm (`.dylib` on macOS) |
| `lib/python315.zip` | CPython's standard library, compressed |
| `lib/python3.15/site-packages/` | The project's Python packages |
| `eco/web/package.json`, `eco/web/node_modules/` | The packages of an npm tree its code requires (here the tree `eco/web`), with their production dependencies, where the tree is in the project |
| `spaces/<space>/` | The code of each cpython space it runs in its process |
| `eco/web/spaces/<space>/` | The code of each node space it runs in its process, under its tree's packages, where Node resolves them from |

On Windows the program is `<app>.exe` and its libraries are `.dll` files, and CPython's home is
laid out as CPython lays one out there: `python315.zip` and `python315.dll` beside the program, and
the project's Python packages in `Lib/site-packages/`. There the two libraries are
`neojac-python.dll` and `libnode.dll`.

The launcher of a node or cpython space's `dist/<app>/` is a shell script on Linux and macOS. On
Windows it is a program, `<app>.exe`, that
runs the interpreter on the code beside it with the arguments it is given and ends with its
status; it needs no neojac, so the directory runs wherever it is moved, as on the other
platforms.

### What the artifact holds

An app's pages are inside its program. Every browser space it serves or shows in its window, as
its bundler wrote it (the document, the code, the style sheets, the fonts and images, a wasm
space's module and the files `jac.toml` lists for the space), and the browser spaces of the
libraries the program loads (stdjac's sign-in pages, at `/__jac/auth/`, and a library's own,
[A package's browser spaces](archwire.md#a-packages-browser-spaces)), are linked into the program
as read-only data, and the program answers a page's files from there. So an app of native spaces
is one file however many pages it has, and a page is answered as its bundler wrote it, byte for
byte, from wherever the program is put.

The files are linked into the program, not stuck on after it: a program signed after it is built
(on macOS, and on Windows) is signed with its pages. A change to a page's source bundles that page
again and links the program again; its code is not compiled again. The files are not read into
memory when the program starts: the system maps them with the program, and a file is answered
from there when it is asked for.

An app that runs a cpython space alone has no program of its own to link them into: its pages,
its own and its libraries', are files in its code's tree, `@app/@jac/pages/`, which only its
program reads and answers as they are.

Copy the artifact to a machine of that platform and run the program; nothing else is needed
there. When an app's artifact changes from a single program to a directory (it starts running a
cpython space in its process, say), the build removes the other form.

## Several arrangements in one artifact

A [profile](archwire.md#profiles) arranges an app another way: the same name, with other spaces
in its `run`. `--profile` builds the app as one profile arranges it. `profiles` in `jac.toml`
puts several in one artifact instead, and its program is whichever **arrangement** is chosen
where it runs:

```toml
[apps.desk]
profiles = ["default", "local"]
```

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph spaces {
    space api: native { svc; }
    space site: browser { entry web; pages.*; }

    app web { run api; serve site; }
    app desk { run site; }
}

graph spaces local {
    app desk { run site, api; }
}
```

- **`profiles` lists the archwire's profiles by name**, and `default` names its unnamed
  `graph spaces` block. A name that is no profile is E1274. A profile that does not declare the
  app arranges it as the unnamed block does. One name alone is an app with one arrangement.
- **`neojac build desk`, with no `--profile`, builds the app as the arrangement that runs and
  serves every space the others do**, here `local`, so its program holds the code of each, and
  bakes a plan for every arrangement into it. With no such arrangement the app does not build
  (E5090: `an app 'desk' in one artifact as profiles none of which runs every space the others
  run`). `neojac run` and `neojac dev` build it the same way.
- **An arrangement runs all of the artifact's native spaces or none of them.** The program is
  one body of native code, in which a call from one native space to another is an ordinary call
  and a scheduled function is the program's, so an arrangement that ran some and not others
  could not leave the others out: it is refused (E5090: `an arrangement 'default' of app 'shop'
  that runs some of its artifact's native spaces and not others`). The arrangements may differ
  in the browser spaces they run and in the cpython and node spaces the program starts in its
  process.
- **`--profile local` still builds one arrangement**: a program that is only that.

Which arrangement a run is:

| In order | Decides |
|---|---|
| `JAC_<APP>_ARRANGEMENT` | The arrangement it names, where the program runs |
| The file `arrangement` in the app's data directory | The one the app's user chose ([An app's data](data.md#where-it-is-kept)) |
| Neither | The first that `profiles` lists |

A name that is none of the app's arrangements, in either place, leaves the first.

The app's user chooses from a page, with `jacUseArrangement(name)`
([Pages](pages.md#the-apps-arrangement)), which asks the app itself:

| Request | Reply's `data` |
|---|---|
| `GET /__jac/app/arrangement` | `{"names": ["default", "local"], "current": "default", "chosen": false}`: the arrangements, the one this run is, and whether it was chosen. `names` is empty for an app with one arrangement |
| `POST /__jac/app/arrangement` with `{"name": "local"}` | The same. The choice is kept. A name that is no arrangement is 400 `rejected` (`desk has no arrangement 'nope': it may be default, local`) |

A desktop app's server then ends, and its window closes and starts again in its own place as the
arrangement chosen
([Hosts](hosts.md#one-program-with-a-server-or-without)). An app with no window is the arrangement
chosen the next time it starts.

In an arrangement that does not run a space the program holds, here `api` as `default`:

- the space's endpoints are not served: a request for one is 404;
- a page's calls of the space are forwarded to its URL in `[apps.<app>.remote]`, as for any space
  the app reaches and does not run ([Crossings](crossings.md#a-pages-calls-go-through-its-app));
- a native space's modules are still part of the program, and start with it, but none of its
  [scheduled functions](server.md#scheduled-functions-schedule) run;
- a cpython or node space the arrangement does not run is not started.

Every arrangement keeps its data in the app's one data directory.

## Stopping an app

`neojac run <app>` builds the app, then runs its program from `dist/` in its own place: the
process that was `neojac run` is the app's program from then on, with the same process id, parent
and terminal. No process of neojac's stands between the app and whoever started it, so a signal
sent to `neojac run` is sent to the app, the terminal's Ctrl-C reaches it once, and the status the
process ends with is the app's own (143 in a shell for an app SIGTERM stopped). On Windows, which
has no such call, the app is a child process `neojac run` waits for, in a job object that ends it
when `neojac run` ends, killed included.

A serving app installs no handler for SIGINT or SIGTERM: either signal stops its program at once.
The one exception is an app that is its container's first process, which Linux sends no signal it
has not asked for: there it asks for both, and each ends it at once all the same, with status 143
for SIGTERM.
What it has kept stays kept, since each call's changes are written when the call returns
([An app's data](data.md#when-the-graph-is-written)).

| The app was started | Stop it with |
|---|---|
| By `neojac run`, in a terminal | Ctrl-C |
| By `neojac run`, in the background | `kill <pid of neojac run>`, which sends SIGTERM: that process is the app |
| By running its program yourself | `kill <pid>` |

A script or a test that only runs an app, and has built it, can start the built program itself.
It is `dist/<app>-<platform>` for an app that is one program, the pages it serves inside it, and
`dist/<app>-<platform>/<app>` for one whose artifact is a directory (an app that runs a cpython or
node space, uses npm or Python packages, or loads shared libraries).
A desktop app's `dist/` holds what its platform installs, so it is run with `neojac run`, or built
with `--program`, which writes its program there in place of the installable:

```sh
neojac build web
JAC_WEB_LISTEN=127.0.0.1:8301 dist/web-macos-aarch64 &
WEB_PID=$!
curl -s -X POST http://127.0.0.1:8301/__jac/call/api/svc/greet -d '{"args": {"name": "curl"}}'
kill $WEB_PID
```

A program a script starts with `&` ignores SIGINT, as the shell makes every background job of a
script do, so stop it with `kill`'s default, SIGTERM.

## Rebuilds

A build does only what a change reaches:

- A space is compiled again when something its compile read has changed: a module, or what a
  directory it holds whole lists. A page added under `pages/`, or removed, is routed by the next
  build, and so is a directory of them.
- The program is built again when its sources have, a module added to a package one of its spaces
  holds whole (`svc.*`) among them.
- A bundle is made again when its bundler says something it read has changed.
- Each part of the artifact is copied again only when what it is made from has changed.

With nothing changed, `neojac build` runs nothing, and on a terminal says `✓ web is up to date`.

`neojac build web --explain` says, for each program of the app, which of its units were made and why, and each program that had nothing to do as `unchanged <out>` ([A project's and an app's report](../toolchain/store.md#a-projects-and-an-apps-report)).

What a bundler read is in `bundle-read.json`, which it writes in its work directory:

```json
{"root": "/home/me/site", "files": ["..."], "missing": ["..."], "globs": ["src/**/*.css"], "public": "...", "env": ["NODE_ENV", "VITE_*"]}
```

| Field | Is |
|---|---|
| `root` | The directory `globs` are from |
| `files` | The files it read |
| `missing` | Paths it looked for and found nothing at |
| `globs` | Patterns for files it would read if they appeared |
| `public` | A directory it copies whole |
| `env` | The environment variables it read: a name, or `PREFIX*` for every variable so named |

Vite's half, `@jac/vite`, writes it from what Vite itself would rebuild for in watch mode (the
bundle's modules and what its Vite plugins watch), with Vite's configuration and what it imports, the
mode's `.env` files, the nearest `tsconfig.json` or `jsconfig.json`, `NODE_ENV` and the `VITE_`
variables. Expo's writes the space's modules as neojac wrote them, the packages its npm tree pins
(`package.json` and `package-lock.json`), `NODE_ENV` and the `EXPO_PUBLIC_` variables; with none
of them changed a phone app is not bundled again, and its Android app is not built again. A
project's own bundler may write the same file. A bundler that writes none runs on every build.

A style-sheet framework that scans the whole project for class names, as Tailwind does by default,
makes every source file something the bundle read, so any edit bundles again. Tell it where the
markup is instead: `examples/jaclang_org` names its site's directories with `@source` in its
style sheet, so an edit to its backend bundles nothing.

## Working on an app

`neojac dev <app>` builds the app, starts it, and watches the project:

```sh
neojac dev web                           # the page is at http://127.0.0.1:8000/
neojac dev web --listen 9000             # at another port
neojac dev web --listen 0.0.0.0:9000     # at another address
neojac dev web --fresh -- --verbose      # no data, and the app's own arguments
```

When a file of the project changes, it builds again as `neojac build <app>` would, which does only
what the change reaches (above), then:

| The build | `neojac dev` |
|---|---|
| Changed what the app's program is or loads as it starts, or a page it carries | Stops the program and starts it again |
| Changed only the page a dev server serves (below) | Leaves the program running |
| Failed | Prints the diagnostics and leaves what is running as it was |

The running program has standard input to itself. While it waits for input, you can edit
its source and let `neojac dev` rebuild it. If the program restarts, what you type next goes
to the new program.

A build writes the artifact while the last one's program runs. On Windows, where a program that is
running cannot be replaced or removed but can be renamed, the program and each library it loaded
are first moved aside beside themselves, as `.<name>.<pid>.was`, and removed by a later build once
no process runs them.

- **What is watched.** neojac checks the project ten times a second. It skips the root's
  `dist/`, every `.jac/`, `node_modules/` and `.git/` directory, and the paths that `exclude`
  under `[project]` in `jac.toml` lists. It watches `jac.toml` and `jac.lock`, so it sees a
  package added with `neojac install --npm`.
- **A build that fails** shows what is wrong, wherever it is: in a module, in the app, or in an
  `archwire.jac` that cannot be read. While it stays wrong, each build shows it again.
- **`--fresh`** applies to the first start only ([An app's data](data.md#a-fresh-start)).
- **A program that ends** is reported with its status, and starts again at the next change.
- **The program is stopped whole.** What the program started (a desktop app's server, a helper of
  its own) is stopped with it, and the program starts again only once all of it has ended, so a
  new run never finds its address still held by the last. On Linux and macOS the program runs as
  a process group of its own, and on Windows in a job object.
- **Stopping.** Ctrl-C, or SIGINT or SIGTERM to `neojac dev`, stops the program, whole, and the
  dev server it started; `neojac dev` then exits with 128 plus the signal's number.
- **`dist/`** holds the app's program as `neojac dev` built it, which does not carry the page a
  dev server serves (below). A desktop app's is in `.jac/build/<app>/app-<platform>/`, and `dist/`
  is left as it was. `neojac build <app>` builds the artifact again with that page: it is
  not a build `neojac dev` made, and links the program again.

### A page from its bundler's dev server

An app's page is served by its bundler's dev server instead of being bundled, when the bundler has
one. The shipped `vite` and `expo` bundlers do; [a project's own](ui-bindings.md#a-projects-own-bundler)
does when its plugin names a `serve` script. The page served is the space whose `base` is `/`, else the first the
app serves; its other pages are bundled, and carried and served by the program, as in the built
app. The program `neojac dev` builds does not carry the page the dev server serves.

- **Where things are.** The dev server listens at `--listen` (`127.0.0.1:8000` without it), and
  the app's program at a free port of its own. `--listen` takes an address with its port, or a
  port alone, which is that port at `127.0.0.1`.
- **What the program still answers.** The dev server asks the program first for every request that
  is not its own, and serves what the program answers 404 to a GET for. So the app's endpoints,
  routes and other pages answer as in the built app.
- **A page edit** is one compile of its space and no bundle: the dev server sees the modules that
  came out different and reloads the open page.
- **A desktop app's** window opens the dev server's page, and closes when its app is stopped or
  started again.
- **A phone app** (one hermes space) is served by Expo's dev server, Metro, to a device or an
  emulator, at the port of `--listen` (8000 without it), and to a browser at that address where
  the space has the packages Expo's web form takes ([UI bindings](ui-bindings.md#expo)).

An app with no page a dev server serves runs as `neojac run` starts it, at its own address, or at
`--listen` when that is given.

`neojac dev` tells the program it starts where it is, with variables you never set yourself:

| Variable | Is |
|---|---|
| `JAC_DEV_LISTEN` | Where the program listens, in place of its own address |
| `JAC_DEV_SERVED` | The page space the dev server serves, which the program does not carry and of which it answers nothing |
| `JAC_DEV_PAGE` | The dev server's page, which a window `show()` opens shows in place of the server's own |

Two more are for a tool that runs `neojac dev` and shows the app itself, as
[`neojac code`](../toolchain/code.md#running-an-app) does:

| Variable | Is |
|---|---|
| `JAC_DEV_FRAMED` | The tool that shows the program's windows, as `<port>:<token>`: every window the program opens, `show()`'s among them, is told to the tool in place of being opened on the desktop ([webwindow](../library/webwindow.md#shown-by-a-tool)) |
| `NEOJAC_DEV_TO` | A file `neojac dev` appends what it does to, a JSON object a line: `{"at": "building"}`, `{"at": "built", "changed": <bool>}` or `{"at": "failed"}` for each build, `{"at": "serving", "space": ..., "page": ..., "browses": <bool>, "lacks": [...]}` when a dev server starts, `{"at": "started", "listen": ...}` when the program does and `{"at": "ended", "status": <int>}` when it ends. `browses` is whether a browser shows the dev server's page: a browser space's always, and a phone app's where its bundler serves it to a browser too and the space has the packages that takes, which `lacks` names when it has not |

## Deployment values

What an app is, and where its parts are, is baked into its program when it is built, from the
archwire and `jac.toml`. Each value that differs between deployments has an environment variable
that overrides it where the artifact runs, so one artifact deploys to staging and production:

| Value | Baked from | Overridden by |
|---|---|---|
| The address a serving app listens on | `127.0.0.1:8000` | `JAC_<APP>_LISTEN` |
| Where the app keeps its data | `.jac/data/<app>` in the project, as an absolute path | `JAC_<APP>_DATA` |
| Where each space it reaches and does not run is | `[apps.<app>.remote]` | `JAC_REMOTE_<SPACE>` |
| Where a cpython or node space's code is, for one the program runs in its process | `spaces/<space>/` beside the program | `JAC_<SPACE>_CODE` |
| The model `by llm()` asks | `[llm.<plugin>] model` | `JAC_LLM_MODEL` ([The model plugins](../language/llm.md#the-model-plugins)) |
| Which arrangement the program is, of those its artifact holds | The first of `[apps.<app>] profiles`, until its user chooses | `JAC_<APP>_ARRANGEMENT` |

`<APP>` and `<SPACE>` are the names uppercased, each character that is not a letter or a digit made
`_`: the space `site_api` is `JAC_REMOTE_SITE_API`.

Other variables are read where the program runs and never baked: `JAC_DEPLOY_KEY` and
`JAC_REMOTE_TOKEN` ([Crossings](crossings.md)), `JAC_FRESH` ([An app's data](data.md)),
`JAC_TICKS_OFF` ([Serving a space](server.md)), and `ANTHROPIC_API_KEY` and `JAC_LLM_ADDRESS`
([The model plugins](../language/llm.md#the-model-plugins)).

The plan also holds what never changes between deployments: the spaces the program is, the pages
it serves and the endpoints they may reach through it, its window, and the spaces it runs in its
process.

### jac.toml for apps

```toml
[apps.web.remote]
knowledge = "https://knowledge.example.com"

[apps.desktop]
profiles = ["default", "local"]

[apps.desktop.window]
title = "Example"
width = 1280
height = 860

[spaces.site]
base = "/"

[spaces.site.ui]
plugin = "react"

[llm.anthropic]
model = "claude-sonnet-5-5"

[auth]
local_users = true
```

| Table | Keys | Page |
|---|---|---|
| `[apps.<app>]` | `profiles` | [Above](#several-arrangements-in-one-artifact) |
| `[apps.<app>]` | A desktop app's `name`, `identifier`, `version`, `publisher`, `icon` and `command` | [Installing a desktop app](installing.md#what-names-the-app) |
| `[apps.<app>.remote]` | A URL for each space the app reaches and does not run | [Crossings](crossings.md#where-the-other-space-is) |
| `[apps.<app>.window]` | `title`, `width`, `height`, `min_width`, `min_height` | [Hosts](hosts.md#desktop-apps) |
| `[spaces.<space>]` | `base`, `npm`, `files` | [UI plugins and bundlers](ui-bindings.md#choosing-a-spaces-plugins), [Packages](../toolchain/packages.md#which-tree-a-spaces-imports-use) |
| `[spaces.<space>.ui]`, `[spaces.<space>.bundler]` | The `ui` plugin and the `bundler` plugin a JavaScript space is built with, and the bundler's settings | [UI plugins and bundlers](ui-bindings.md#choosing-a-spaces-plugins) |
| `[<abstraction>]`, `[<abstraction>.<plugin>]` | The plugin that carries out an abstraction (`store`, `auth`, `transport`, `llm`, `jobs`, `schedule`, `limits`, `files`, `mail`), the abstraction's own settings (`[auth] local_users`), and each listed plugin's settings | [Plugins](plugins.md) |

An app that reaches a space it does not run, with no URL for it, does not build:

```text
archwire.jac:6:5: error[E1212]: app 'desk' reaches space 'api' but doesn't run it: give its URL in jac.toml's [apps.desk.remote]
```

Give a placeholder and set `JAC_REMOTE_<SPACE>` where it runs if the address is known only there.

### A page its host puts anywhere

A browser space's `base` is the path an app serves it at, and its document names its files from
there: `base = "/page/"` writes `<script src="/page/__entry.js">`. A page whose files another
program serves wherever it wants (one for each release of a tool, say) takes a relative `base`
instead, with no `/` before it. Its document then names its files relative to
its own address:

```toml
[spaces.code]
base = "page/"
```

`neojac emit-js code` writes `index.html` with `<script src="page/__entry.js">`. Served at
`https://tools.example/r/0.5.8/`, the page loads `https://tools.example/r/0.5.8/page/__entry.js`,
and served at `/`, it loads `/page/__entry.js`. Its modules import each other relative to
themselves already.

An app may serve such a space too, and serves it at `/`: its document there, and its files beside
it as the base names them (`/page/__entry.js`). So one page is both the app's own and the one a
host puts elsewhere, built once. A library's space is served at a path from `/`, and one with a
relative base is refused (E2341).

An app of pages alone (one that runs no space) is built for the path another program serves all of
it under with `--under <path>`: each page the app serves is served below that path, a space whose
`base` is `/` at the path itself and one at `/admin/` at `<path>admin/`, a package's pages too. Its
documents name their files there, so the files are served as they are. Since another program
serves them, the artifact is the pages alone, as files, a directory of each under `pages/`
(`dist/game-<platform>/pages/<space>/`), and the app has no program of its own: none is built.
This is the one build whose pages are files: every app with a program carries its pages inside
it.

```sh
neojac build game --under /play/7/   # the page at /play/7/, a space at /admin/ at /play/7/admin/
```

The path is absolute: `--under play/7` is refused, and a path with no `/` at its end is taken as
one with it. An app that runs a space is refused `--under`, since what it answers at its own paths
(its endpoints, its routes) is not placed by it. `neojac dev` does not take it.

## What goes wrong

| Symptom | Cause |
|---|---|
| E1212 | An app reaches a space with no URL in `[apps.<app>.remote]` |
| E1274 | `--profile`, or `profiles` in `jac.toml`, names no profile of the archwire |
| E5090 | An arrangement the build does not make yet ([Hosts](hosts.md#what-is-rejected)) |
| E5160 | An npm tree's packages are not installed as `jac.toml` and `jac.lock` say: `neojac install` |
| `bundling site with vite` fails, with Vite's own error | The bundler's error: a file a module imports missing, a Vite plugin its configuration names not among the tree's packages |
| `<app> can't start with the data it kept in ...` | The program's types changed under kept data ([An app's data](data.md)) |
| `<app> can't listen on <address>: Address already in use` (on Windows, `Only one usage of each socket address ... is normally permitted`) | Another program listens on its address: set `JAC_<APP>_LISTEN` ([Serving a space](server.md#the-shortest-server)) |
