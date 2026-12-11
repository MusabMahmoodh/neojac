---
description: The build cache - where it is, what it keeps, its size and what is deleted over it, NEOJAC_CACHE_DIR and NEOJAC_CACHE_SIZE, builds running at once, and exactly when a build or a module is compiled again.
keywords: build cache, cache, cache size, CACHEDIR.TAG, up to date, incremental build, rebuild, fetched
---
# The build cache

A build compiles each module on its own and keeps what it compiles in the build cache: a directory of your own, shared by every build you run. A rebuild compiles only what an edit changed, and a build with nothing changed does nothing at all.

```sh
neojac build main.jac -o main     # compiles main.jac, what it imports, and the runtime's modules
neojac build main.jac -o main     # nothing changed: does nothing
```

On a terminal the second build says so:

```text
✓ main is up to date
```

A release of neojac carries its runtime compiled, so the first build of a program compiles the program's own modules and takes the runtime's from the release ([below](#what-a-release-carries-compiled)). A neojac built from source carries none, and its first build of anything compiles the runtime's modules too; every later build, of any program, finds them in the cache.

## Where it is

| Platform | Directory |
|---|---|
| macOS | `~/Library/Caches/neojac/2/` |
| Linux | `$XDG_CACHE_HOME/neojac/2/`, or `~/.cache/neojac/2/` when `XDG_CACHE_HOME` is unset |
| Windows | `%LOCALAPPDATA%\neojac\2\` |

`NEOJAC_CACHE_DIR` names another directory instead: the cache is then `$NEOJAC_CACHE_DIR/2/`.

```sh
NEOJAC_CACHE_DIR=/tmp/jaccache neojac build main.jac -o main
```

`2` is the format of what the cache holds. A neojac that keeps another format keeps it in a directory of that name beside this one, and neither touches the other's: an older neojac's `1/` stays until you delete it.

Beside the format's directory, neojac keeps `fetched/`: what a command downloads the first time it needs it, such as a target's Rust standard library, or the browser `neojac browse` drives ([browse](browse.md#the-browser)). It is a cache too: anything in it is fetched again when it is missing. `browse/` beside it holds the directories of the browser sessions that are open.

Deleting the cache when no build is running is safe: the next build makes it again, and compiles everything once more.

### What neojac writes out of itself

A release of neojac is one file, which carries its runtime, its toolchain and its documentation inside itself, compressed ([What one download contains](../start/index.md#what-one-download-contains)). neojac reads Clang's headers from there as it compiles. Everything else is opened as a file by something that takes a path (the linker, `rustc`, CPython, Node, an editor that goes to a definition in the runtime), so neojac writes it out the first time it is needed, a part at a time, and reads it there from then on. It never writes beside its own executable, so a release may be installed read-only.

| Beside `2/` | What it is |
|---|---|
| `store/<id>/` | The parts written out, laid out as they are named inside neojac: `rt/`, `lib/targets/<target>/`, `lib/cpython/lib/`, `lib/rust/`, `lib/objects/`, `lib/typescript/`, `docs/`. `<id>` names everything a neojac carries, so each release has its own, and two installs of one release share it |
| `linked/<id>/` | For a neojac built from source alone: CPython and Node each as the shared library neojac loads into its own process and a program using Python or npm links, which a development build links here from the archives of its checkout the first time it is needed, saying `building this neojac's CPython`. A release carries both already linked ([below](#what-a-release-carries-compiled)) and writes nothing here |
| `cross/<version>/<platform>/` | Another platform's neojac of the same release, fetched the first time a build for that platform needs what only that one carries: its C libraries, its CPython, its Node ([build](build.md#--target-building-for-another-platform)). It is checked against the release's checksum, and read as neojac reads itself |

In `2/`, `names/` holds links to neojac under the names other tools start it by (`rustc`, `cargo`, `rustdoc`, each target's C compiler and archiver, which a crate's build script runs, and `python3.15` and `node`, each in a directory of its own, which a virtual environment, an npm script and `process.execPath` name): started by one of those names, neojac is that tool. `own/` holds the name `neojac` itself where a neojac's own file has another name, as the program of the app Neojac has in a macOS bundle and in the Debian package: started by the app's name a neojac is the app, so it runs a command of its own, and gives an agent or a build script its path, by this one. On Windows each is a small launcher in place of a link (`python\python.exe` for Python), which carries the path of the neojac that made it and the store it reads, so it runs that neojac in any environment.

- A part is written under a name of its own and renamed into place whole, so two commands that need the same part at once both find it complete.
- Nothing here is ever out of date: a part is named by the neojac that carries it, and a library neojac linked of its parts by the neojac and the parts it was linked of. Delete any of it, or all of it, and the next neojac command that needs a part writes it out again. Until one does, what reads a part by its path without neojac finds it gone: a program a plain build linked with Python, which reads the standard library there ([Python](../interop/python.md#what-a-program-using-python-carries)), and a virtual environment's `python` started by itself.
- An older release's `store/`, `linked/` and `cross/` directories stay until you delete them. They are not counted in the cache's size ([below](#its-size-and-what-is-deleted)).
- A neojac built from source carries nothing: it reads the directory [`NEOJAC_STORE`](../reference/environment.md) names, where it stands, and writes no `store/`. Its names are made in `names/` all the same.

### What a release carries compiled

A release is built with its runtime already compiled for its platform, and a build reads that as a layer under the cache: what the cache does not hold is looked for there, under the same name, before anything is compiled.

| In `store/<id>/lib/` | What it is |
|---|---|
| `objects/<platform>/` | The compiled units of the runtime's and the standard library's modules, and of the standard plugins, with each module's record ([below](#modules-taken-from-an-earlier-build)), what the ownership check found of it, what each of its functions can raise, and its interface, which is what the rest of a program reads of it: what the release's own build and check made of two programs: a plain one that imports every module of the runtime and of the standard library a program can import on the platform, and an app |
| `hosts/<platform>/` | CPython and Node, each as one shared library with what Jac code reaches it through (`libneojac-python`, `libneojac-node`; on Windows `neojac-python.dll` and `libnode.dll`, each with its import library). neojac loads each into its own process to be `neojac python`, `neojac node`, `neojac npm` and `neojac npx` and to do its own work with packages, and a program that uses Python or npm links the same library and has a copy beside it. The release's build links them, on every platform, so nothing is linked on your machine and a release carries none of the archives they are made of |
| `typescript/<version>/` | The TypeScript neojac reads npm types and a project's TypeScript with, so a first check needs no network for it |
| `held/<package>.<space>/` | The pages a package neojac carries serves of its own (stdjac's sign-in pages), compiled to JavaScript, so an app's build compiles none of them |

- A unit is taken when the program's code for that module is the code the release compiled: the cache names a unit by its content, and so does the release.
- A module's record is taken when what the module can see is as the release saw it: its own source, what the modules it imports declare, and the build's options. A plain build's code for a module assumes nothing of the rest of the program: where a field of a class lies is read from the program's own unit, and which method a call reaches from the table of the object's own class, so a program's own classes, and its overrides of the runtime's methods, change none of the runtime's code.
- What is compiled on a first build is then the program's own: its modules, with what the compiler makes for its types (a generic function called with one, the codec of a node), and the program's unit. An app's plan and its pages are data in an object of the program's own, which the runtime's code reads, so no module of the runtime is compiled for one app.
- What the ownership check found of a carried module, and what its functions can raise, stand for a program the same way: by the module's own source, what the modules it can see declare, and the options. A first build or check then analyses the program's own modules. A program's own modules are not among what a carried module's analysis read, so they change none of it.
- A module the release carries is read by its interface: its declarations, and the bodies that are compiled into their callers. None of its other bodies is read, so a first build parses and checks the program's own source. An interface is in two records: what the module's source says, and what its analysis found, which is kept for what the module sees (each module it can reach, with its source and the plugins the project binds into it). A module of stdjac or a plugin sees what the project binds, so the release's record of it stands for a project bound as the release's app is; for another, the first build reads and checks the module and keeps its own record in the cache, beside any other program's. A module that asks a question of the whole program at compile time (stdjac's routes, which read every `@restspec`) is read and checked by every build. A build whose settings are not the release's own reads the runtime where it stands, bodies and all, and compiles it once into the cache: one with reference counting or without a collector, one that enforces a memory rule, a `--release` build, and a build for another platform.

A neojac built from source carries none of them, and reads the directory [`NEOJAC_STORE`](../reference/environment.md) names: its build lays `lib/objects/`, `lib/typescript/` and `lib/held/` there, with an `ID` that names the neojac that made them. The records there, the library and the pages are taken by that neojac alone; another one, built later from changed source, takes the units, which are named by their content, and makes the rest itself.

## What it keeps

| In `2/` | What it is |
|---|---|
| `CACHEDIR.TAG` | The file that marks the directory as a cache ([the cache directory tag](https://bford.info/cachedir/)), so backup tools can leave it out |
| `objects/` | Compiled units: each Jac module compiled for a target, each C file, each C module's interface, each Rust crate, and the shared library a plain build links a program's Rust modules into. And each Jac module's record: what a later build takes the module by ([below](#modules-taken-from-an-earlier-build)) |
| `size` | How many bytes the cache holds, as the builds that added to it counted |
| `lock`, `size.lock` | The locks builds hold while they run, and while one adds to `size` |
| `sweep.lock`, `trash/` | The lock of the one build deleting what is over the cache's size, and what it has taken out of `objects/` and is deleting |
| `claims/` | An empty file for each Rust crate and build script's run a build has made here, which a build locks while it makes that one |
| `compilers` | Each neojac's identity, remembered by its executable's size and time so that it is computed once |
| `pystubs/`, `jsstubs/`, `typescript/` | What a build learned of Python packages' and npm packages' types, and, for a neojac that carries none, the TypeScript it reads npm types and a project's TypeScript with. The TypeScript is one entry: placed whole, deleted whole, and fetched again by the next command that needs it |

A compiled Jac module is kept under a hash of the code generator (LLVM, and neojac's use of it to compile a unit), the target and the module's content, so a module that no edit touched is never compiled twice, by any build of neojac with that code generator: a neojac built from an edited compiler compiles again only the units whose code it generates differently. A C file is kept under the Clang that compiles it, its command line and every file it read, so it is compiled once for every copy of a project, every install of the same release, and every neojac with the same Clang. A program's C files are looked up together first: when no file any of them read has another size or time than at the last build, each one's object is the one that build found.

A Rust crate is kept under the rustc that compiles it, its command line and every file it read, each named by what it holds: the standard library's crates by where they are in the toolchain, not by where the toolchain is. Two neojacs with the same Rust toolchain, in two checkouts or two installs, compile a crate once. What a crate's build script writes (its `OUT_DIR`) is a folder of `objects/` that one run of the script makes and no build writes again: a script that runs with other inputs gets another folder, and a build whose inputs a script has run with reads that run's folder where it is.

### Its size, and what is deleted

Nothing in the cache is ever out of date: an entry is named by everything it was made from, so an edit makes a build look for another entry and leaves the old one as it was. What is deleted is deleted to keep the cache to a size, and only costs compiling it again.

One entry is read by a program as well as by builds: the shared library of a plain build's Rust modules, which the program loads from the cache ([build](build.md#--release)). The build records the program in the entry, and the cache keeps the entry while that program stands as the build wrote it, however long ago it was built; deleting the program, or building another over it, lets the entry go. An app's program is recorded where the build placed it: in its artifact, or at what `-o` names. A copy of the program, or the program moved elsewhere, is not recorded: once the cache deletes the library it does not start until it is built again, which makes the library again. A program built with `--release` or for a place holds its Rust itself, and reads nothing here.

`NEOJAC_CACHE_SIZE` is that size: a number of bytes, or one followed by `K`, `M` or `G` (`500M`, `20G`). Unset, it is 10G.

```sh
NEOJAC_CACHE_SIZE=20G neojac build main.jac -o main
```

- A build marks each entry it uses as used now, and counts what it adds. That is all it does to the cache while the cache is under its size: its work there is in proportion to what it used, however much the cache holds.
- When the cache is over its size, a build that finishes deletes the entries used longest ago, and what it used itself last of all, but none a program holds (above), until the cache holds three quarters of its size. Nothing waits on it: it lists and sizes the entries without a lock, then takes them out in holds of the cache's lock alone of a tenth of a second at most, each when no other build is inside, and gives the lock back between them; another build that starts meanwhile goes on at once. One build deletes at a time, and a build that finds another deleting leaves it to that one. An entry another build used since it was listed stays, and a directory is moved into `trash/` while the lock is held and deleted after, so a sweep that dies leaves its trash to the next.
- An edit compiles again only the units it changed: the module's own, the program's own unit, and a unit that took in a copy of a function the edit changed, to inline it ([build](build.md#--release); a `--release` build takes in more).
- A plain build's unit of a module is the same in every program that imports the module, so one program's build uses what another's compiled: the runtime and the standard library are compiled once for all of them. The units they replace stay until they are the ones used longest ago, so an edit undone finds them.
- A unit does not say where its project stands. A traceback names a file by its place under the project's directory, and the program's own unit holds where that directory is, so the same project in another directory (a second checkout, a worktree) takes the units the first compiled and names its own files. A module that reads `__file__` holds the path, and is compiled for the directory it stands in.
- A program deleted, or built with other options, leaves what it was made from in the cache. Alternating `neojac build main.jac -o main` and `neojac build main.jac -o main --release` compiles each of the two once.
- What a build that died left behind is counted when the cache is next measured, and goes as anything else does.
- Another format's directory beside `2/` is never touched.

## Builds running at once

Builds share the cache. Every command that uses it (a build, a check, a port, an absorb) holds the cache's lock, shared, from its start to its end, and a step inside a command (a port's check of what it writes, a reading of TypeScript) runs within the command's hold, never between two of its own. Entries are taken out only by a command that holds the lock alone, so none deletes what another is using, nor what a step of its own is about to read. When a command dies, the operating system releases its lock.

- Builds starting at the same moment into a cache that does not exist yet all succeed: the directory is made whole under a name of its own, with its tag, and moved into place.
- Builds that compile Rust crates run side by side, in one cache as in two. A build claims a crate, or a build script's run, while it makes it (a file of `claims/` it holds a lock on, which the system releases if the build is killed). Another build that needs the same one leaves it and does its other work; with nothing else to do it waits, and says so: `neojac: waiting for the crates another build is compiling`. Then it reads what the first made, or makes it itself if the first failed.
- A directory `NEOJAC_CACHE_DIR` names that holds files but no `CACHEDIR.TAG` was not made by neojac, and is refused rather than emptied:

```text
neojac: the build cache /tmp/jaccache/2 holds files and no CACHEDIR.TAG: neojac keeps its cache in a directory of its own, and deletes there what was used longest ago once it is over its size
```

## When a build has nothing to do

A build also records what it read, in the project's `.jac/build/` ([Projects](projects.md)), one record for each output. The next build of that output has nothing to do, and does not touch the output, when all of these are as they were:

- the compiler: the same neojac executable, by whatever name it was run, with the same toolchain (what it carries, or what `NEOJAC_STORE` names);
- the command line: the same arguments, with the paths in it made absolute;
- the output: as the last build left it;
- every file the build read: each module, annex, `jac.toml`, C source and header, package declaration;
- every path the build looked for and did not find: a platform variant (`main.linux.jac`) or an annex that did not exist then makes the build stale once it does;
- every directory it scanned for annex parts (`main.<part>.impl.jac`): a new part makes it stale;
- every environment variable it read: changed, set where it was unset (even to an empty value), or unset. For a family of variables read by prefix, a new member counts too. The record keeps a digest, never a value;
- the project's wiring: its `archwire.jac` judged whole and found right, with nothing of it changed since ([below](#the-archwires-record)).

A file the build never looked for (notes, the program it wrote, `.jac/`) changes nothing, whatever it does to the directory's time. A build with `--emit-ir` or `--verify-reuse` always runs.

When a build does run, it compiles only the modules whose code changed, and links. A module rewritten with the same content compiles nothing.

### The archwire's record

Every command judges the project's `archwire.jac` whole: every file under it, whichever program the command was run for ([What a command judges](../language/modules-wiring.md#what-a-command-judges)). That judgment is of the project and not of a program, so it is made once and recorded once, in `.jac/build/` beside the builds' records. It stands while these are as they were:

- the compiler, `archwire.jac` and `jac.toml`;
- the wiring of every Jac module under it: the imports it writes, its `__all__`, and which of the names wired into it it spells;
- what its own engine read of every Python, JavaScript and TypeScript file under it: its imports and the names it gives;
- every file of a crate or a C module `jac.toml` holds;
- which source files and folders each of its directories holds.

So an edit is judged for what it changes:

| An edit | What the next command does |
|---|---|
| A function's body, a comment, a file that is no source | Nothing for the archwire. A program that loads the module is built, with no judging; any other is up to date |
| An import, a wired name no longer spelled, a file added or removed, `archwire.jac` itself | Judges the archwire once, whichever program it was run for. A program that reads nothing of what changed is then up to date, and its build does nothing more |
| Something that breaks the wiring | Every command reports it, for every program, until it is mended |

`neojac check` reads the same record: a check of a program whose project's wiring stands judges none of it again.

Commands started together on a project whose wiring changed judge it once between them: the first judges, and the others wait for what it finds, their status line saying so. `neojac test`, which builds its test modules together, pays for one judgment and not one for each.

## Modules taken from an earlier build

A plain build keeps, beside each module's compiled units, a record of the module: its objects, by their names in the cache, the functions other modules may take copies of to inline, and what it refers to. The next build of a program that holds the module takes it from the record, as it is, and generates no code for it. It does when all of these are as they were:

- the module's own source, annexes included;
- what the modules it can see declare: their text but for the bodies of their functions. A module of the project sees every module of the program; a module neojac carries (the runtime, the standard library, a standard plugin) sees the modules it imports, and theirs. An edit inside a function's body changes this for no module; a new function, parameter, field, global or import does for every module that sees the edited one;
- what the bodies of the functions its code refers to decide for their callers, which the compiler works out for every function: whether it can raise, what it borrows, what it needs of the place it runs. An edit that changes that for one function has the modules that refer to it generated again, and no others;
- the facts of what it can see: the platform and the build's options, the layouts of the classes of those modules, which of them start when;
- what the module's code holds of the build that no source of it says: an app's plan, which the archwire and `jac.toml` make (the spaces it runs, the pages it serves and at what base, its profiles' arrangements, its settings, where it keeps its data), is in the code of the runtime's module that reads it. A change to the plan, moving the project elsewhere among them, has that module generated again;
- the compiler;
- what the module's code saw of each module whose functions it calls: those of that module's functions small enough to take a copy of. An edit to a large function there changes nothing here. An edit that changes a small one, or makes a large one small, has every module that calls into that module generated again.

A record a build takes is left as it is: which records a program's functions were found to agree with is kept once for the program, beside them, so a build that takes the runtime's modules writes nothing of them.

So an edit inside one function's body generates code for that module, and for the modules that could have taken a copy of what changed. Anything else that is edited generates the program's code again; what that code compiles to is still taken from the cache, unit by unit, wherever it is the same.

The program's own unit (what is the whole program's: its classes' numbers, how a virtual call picks its method) is kept the same way, under the program's facts, what each module lets others copy, and the names and sizes of what the unit holds; a build that finds it neither generates copies for it nor compiles it.

A plain build, and a check, also keep what the ownership check found of each module, beside its record, with what each function's own body writes and calls. The next build does not check a module's ownership again when the module's source and what every module declares are as they were, the check reported nothing of it, and each edited function reaches what it did: the fields it and everything it calls may write. A call added to a function that writes nothing new changes that for no one. An edit that does change it has the modules whose check read the edited module checked again, and a module that is generated is always checked, since generating its code reads what the check finds. Whether each function can raise is kept the same way, with what it calls: after an edit only the edited module's bodies are read again, and the rest is worked out from what was kept. The answer for the whole program, which every function's own depends on, is kept once for the program, and stands while no function's calls changed.

A `--release` build, and one under the `nogc` memory profile, compile the program as a whole and take no module from a record.

A build that takes modules from records makes the same program as one that takes none. `--verify-reuse` checks that on a build: it works out which modules the build would take, generates every module's code all the same, and compares each of those records with what the code generated now comes to. It fails, naming the modules, when one differs:

```text
neojac: what the build cache holds of m3 is not what the sources make now: 1 of the 23 modules a build would take from it
```

That is a defect in neojac (a record kept under too little of what it was made from), or a cache that something else wrote to. The build after it takes nothing stale: the check leaves the records it made.

Apps follow the same rule, step by step: a space is compiled again only when something its compile read changed, bundled again only when a file its bundler read changed or a path it looked for appeared, and the program rebuilt only when its sources changed ([Building apps](../apps/building.md)).

## The same bytes

A plain build of the same sources to the same output path writes the same bytes from an empty cache and from a full one. A plain build's program names the cache where it runs with a library there (its Rust modules' library), and on macOS its debug map names the cache's object files by where they are on the machine that built it; a `--release` build is linked with neither, so it is the same bytes wherever it is built ([build](build.md#--release)).

## What goes wrong

| Message | Cause |
|---|---|
| `the build cache <dir> holds files and no CACHEDIR.TAG` | `NEOJAC_CACHE_DIR` names a directory with other files in its `2/`. Name an empty or new directory |
| `cannot make the build cache <dir>` | The directory cannot be created: check its parent's permissions |
| `waiting for the crates another build is compiling` | Not an error: another build in this cache is compiling Rust crates this one needs, and this one reads them once they are made |
| `NEOJAC_CACHE_SIZE is the build cache's size in bytes, or with K, M or G after it (10G), not '<value>'` | The variable holds something else: write a number, or one with `K`, `M` or `G` |
