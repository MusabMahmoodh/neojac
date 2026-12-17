---
name: using-npm-packages
description: Use when Jac code needs an npm package or a Node built-in module (lodash, nanoid, date-fns, node:path...), in a native program or in a browser or node space - neojac install --npm, npm trees in jac.toml, imports by quoted name, CommonJS default imports, how values cross, and what TypeScript declarations check.
---
# Using npm packages

## When to use this

Use it when Jac code imports JavaScript: an npm package, or one of Node's `node:` modules.

- In a **native program**, Node runs inside the program's process.
- In a **browser** or **node** space of an app, the space is compiled to JavaScript and the
  package is bundled or loaded by Node.

Load `writing-jac` first. Pages and components themselves are `pages-and-components`; spaces and
apps are `building-an-app`.

## Before you start

```sh
neojac docs npm              # imports, checking, values both ways, exceptions, Node's loop
neojac docs host             # what a node and a browser space reach
neojac docs JsObject         # the same page, at its values
```

A project's npm packages are an npm tree of its `jac.toml`: a `[npm."<directory>"]` table, named
by the tree's directory from the project's root (`eco/web`, or `.` for a package at the root),
which is the `package.json` of that directory. Look for one in `jac.toml`; the first install
makes it. An import resolves in the project's only tree, the one its space names
(`[spaces.<space>] npm = "<directory>"`), or the one its space holds. Never write `package.json` by hand: neojac writes it, in
the tree's directory, from `jac.toml`.

## Steps

1. **Install with `neojac install --npm`**, never a system npm: it runs the npm of the Node
   neojac embeds, and records the packages in `jac.toml` and what was resolved in `jac.lock`.

```sh
neojac install --npm nanoid lodash --tree eco/app   # --tree names the tree's directory; needed only to make the first, or among several
neojac install --npm @types/lodash              # declarations, for a package that ships none
neojac install                                  # on a fresh clone: everything jac.toml lists
```

2. **Import by the package's quoted name.** Each name is an ES export. A CommonJS package
   (lodash, most older packages) exports only `default`: import that and reach its functions as
   attributes. An ES package (nanoid) exports names.

<!-- example: not checked: needs nanoid and lodash installed in node_modules -->
```jac
import from "lodash" { default as _ }
import from "nanoid" { customAlphabet, nanoid }

with entry {
    pairs: list[list[int]] = _.chunk([1, 2, 3, 4], 2);
    make = customAlphabet("abc", 8);
    id: str = make();
    print(pairs, len(nanoid(10)), len(id));
}
```

Prints `[[1, 2], [3, 4]] 10 8`. Node's built-in modules need no install:

```jac
import from js { js_error }
import from "node:path" { basename, join }
import from "node:url" { URL }
import from "node:vm" { runInThisContext }

with entry {
    print(join("docs", "interop"), basename("/x/y.txt"));
    u = URL.new("https://example.org:8080/docs?q=jac");
    port: int = int(u.port);
    print(u.hostname, u.searchParams.get("q"), port + 1);
    arr = runInThisContext("[1, 2, 3]");
    xs: list[int] = arr;
    print(str(arr), xs);
    try {
        runInThisContext("(() => { const e = new Error('x'); e.code = 'ENOENT'; throw e; })()");
    } except RuntimeError as e {
        print(js_error(e).code);
    }
}
```

```output
docs/interop y.txt
example.org jac 8081
1,2,3 [1, 2, 3]
ENOENT
```

3. **Convert at the boundary.** An object, array or function JavaScript gives is a `JsObject`:
   - `C.new(args)` is `new C(args)`; `o.f()` calls with `o` as `this`.
   - Annotate to convert: `xs: list[int] = arr` copies an array into a list natively, a plain
     object into a `dict`. On a JavaScript host an array JavaScript gives stays JavaScript's own,
     and goes back as the same array; `js_array(items)` makes one from Jac. `str(arr)` is
     JavaScript's `String()`, `1,2,3`.
   - `undefined` is `None`; `null` is `JsNull` from `import from js { JsNull }`.
   - An `int` past 2**53 sent to JavaScript is `OverflowError`.
   - A Jac function JavaScript calls binds JavaScript's arguments by its parameters, on every
     host: one left out is its default (None where it has none), and arguments past what it
     names are dropped, as JavaScript drops them, or are its `*rest`.
   - A Jac function JavaScript holds is a JavaScript function, one per Jac function (its face,
     no `Proxy`): on a JavaScript host a property either side sets is the other's, and `new f()`
     constructs with `f.prototype`. An async function's face is an async function, a
     generator's a generator function.
   - JavaScript's `TypeError` and `RangeError` arrive as `TypeError` and `ValueError`, anything
     else as `RuntimeError`; `js_error(e)` is what was thrown, with its `.code` and `.name`.
   - Where a value's type is not known and JavaScript's own meaning is wanted, `js` has each
     operation as a function: `js_truthy(x)` for `!!x`, `js_add`, `js_sub`, `js_mul`, `js_div`,
     `js_pow`, `js_mod` for `%`, `js_shl`, `js_shr`, `js_ushr`, `js_band`, `js_bor`, `js_bxor`
     for the shifts and bitwise operators, `js_lt`, `js_le`, `js_gt`, `js_ge`, `js_inc`,
     `js_dec`, `js_number`, `js_same` for `===`, `js_typeof`, `js_item(o, k)` and
     `js_set_item(o, k, v)` for `o[k]` and `o[k] = v` (whose value is `v`), `js_delete(o, k)`
     for `delete o[k]`, `js_rest(o, ["a", "b"])` for `{ a, b, ...rest } = o`,
     `js_unpack(o, 2, True)` for `[a, b, ...rest] = o` of any iterable,
     `js_method(o, "join", ", ")` (a symbol's key too), `js_iter(x)` for `for ... of`, `js_for_in(o)`, `js_meta()`
     for `import.meta`, `js_new_target()` for `new.target`, `js_prototype(f)` for
     `f.prototype`, `js_as_method(f, "m")` for an object literal's method `m` (`f` takes the
     object first), `js_global(name)`, `js_async_generator(g)` for a Jac async generator as
     JavaScript's own (`neojac docs js_add`).
   - A Jac async generator crosses as JavaScript's async generator, and a coroutine as a promise
     of its result, on every host; on every host `async for` takes JavaScript's async
     iterables (`Symbol.asyncIterator`, a stream).
   - A project's JavaScript file that imports a module's `glob` reads it live, but a global of a
     function type and the module's default, which it takes as they stand once the module has
     started: assigning one of those again is E2311. Keep such a function in a global the file
     does not import, and give the file a function that calls it.
   - On a JavaScript host a class may derive from a JavaScript class (`class AppError(Error)`):
     JavaScript makes it, its `init` is the constructor and calls `super.init(...)` once, before
     it uses `self` (`neojac docs E2252`). A class may also derive from a global of type `any`
     (`glob Plain: any = globalThis.Set; obj Tally(Plain) {}`), which JavaScript makes it over
     where its statement runs; a global of another type is E2312.
   - A project's file imports a Jac module's forwarder, which gives exactly the module's public
     names. A `.d.ts` beside the module (`kinds.d.ts` beside `kinds.jac`) is its face to
     TypeScript, held to the module by `neojac check`: E2313 for a name the module does not give,
     E2314 for one it gives and the face lacks, E2315 for a value declared as a type.

4. **Check, build, run.** A project is built by its apps. With `space cli: native { entry main; }`
   and `app cli { run cli; }` in the archwire's `graph spaces`, the app `cli` is the program.
   `main.jac`, as every module of a project, opens with a docstring that says what it owns
   (E2377):

```sh
neojac check main.jac
neojac run cli                      # build the app, then run it
```

A native program that imports JavaScript links Node, so it is over 100 MB, and builds only for
the platform neojac runs on. `neojac build cli` writes it in `dist/cli-<platform>/`, with the
packages its code requires beside it.

5. **In an app's space**, import the same way. A node space serves its `:pub` functions:

<!-- example: not checked: a module of a node space, with npm imports -->
```jac
"""Ids made with nanoid, and lists cut into pairs with lodash."""

import from "lodash" { default as _ }
import from "nanoid" { nanoid }

def:pub make(n: int) -> list[str] {
    return [nanoid(n) for _i in range(2)];
}

def:pub pairs(xs: list[int]) -> list[list[int]] {
    return _.chunk(xs, 2);
}
```

with `space ids: node { api; }` and `app ids { run ids; }` in the archwire; `neojac check --space
ids`, then `neojac run ids`. In a browser space a page imports `import from "date-fns" { format }`
and the bundler takes the package; check with `neojac check --space <space>`.

## What a correct result looks like

- `neojac check` prints nothing; the program prints what the examples show.
- `jac.toml`'s `[npm."<directory>".dependencies]` lists the packages; `jac.lock` has a `[npm."<directory>"]`
  table; `<directory>/node_modules/<pkg>` exists.
- A node space answers `curl -X POST http://127.0.0.1:<port>/__jac/call/ids/api/pairs -d '{"args": {"xs": [1, 2, 3]}}'`
  with `{"ok":true,"data":[[1,2],[3]]}`.

## Mistakes to expect

| Symptom | Means | Fix |
|---|---|---|
| W1100 `cannot find module 'x'` | Not among the packages of the tree the module resolves in | `neojac install --npm x` |
| E5160 `the packages of npm tree ... are not installed` | `jac.toml` or `jac.lock` changed, or a fresh clone | `neojac install` |
| E1288 `imports from npm, and jac.toml declares the trees ...` | Several trees, and the space names none | `npm = "<directory>"` under `[spaces.<space>]` in `jac.toml` |
| E1145 `module 'x' has no 'y'` | The package's declarations do not export `y` | Check the name; for CommonJS import `default` |
| `ImportError: cannot import name 'chunk' from 'lodash'` at start-up, though `check` passed | A CommonJS package's property imported as a named export, in a project with no declarations for the package (with `@types/lodash` installed, `check` reports it as E1145) | `import from "lodash" { default as _ }`, then `_.chunk`; install the package's declarations so `check` catches it |
| `AttributeError: ... has no attribute 'nope'` | A property the object lacks, looked up at run time | Attribute names are not checked; fix the name |
| `TypeError` where a Jac type is annotated | The JavaScript value is not that type | Annotate what it is, or convert |
| E1219 in a browser space | A package another `ui` plugin owns (`solid-js` under React) | Use the packages of the space's own `ui` plugin |
| E5090 | A JavaScript import in a build for another platform | Build for this platform |

Only imported names are checked, and only against `.d.ts` files: the package's own or its
`@types/<pkg>`. A package with neither is dynamic.

## Where to look things up

- `neojac docs npm`: resolution, declarations, values both ways, Node's event loop, `neojac node`.
- `neojac docs host`: node spaces (what they refuse: `:prot`, walker endpoints, JSX).
- `neojac docs apps/pages`: npm packages and style sheets in a browser space.
- `neojac docs apps/browser-js`: the browser's own objects from a browser space, no package needed.
- `neojac help npm`: the `neojac npm` command (`neojac help node` for `neojac node`).
