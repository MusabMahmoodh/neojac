# Working on this app

A neojac app (Jac, compiled): a native server, and a page that runs in the browser. It builds, runs and passes its tests as it is.
**Copy the patterns in these files before looking anything up.** This card has what differs from Python and JavaScript.

## Where things are

| To do this | Copy from |
|---|---|
| Add a module, or give a page a server function | `archwire.jac`: name the module in `graph layers` and its space, wire the function to the page. Modules do not import each other |
| Keep data, lock a read that is followed by a write | `save_post`: `svc.jac` declares it, `impl/svc.impl.jac` has its body |
| A function the page calls | `add_post` (`:pub` anyone, `:prot` signed in, no tag: the project's own programs) |
| An HTTP route with your own path, status and JSON | `one_route`, `add_route` |
| Live updates | `watch_posts`, and the `async for` in `pages/impl/index.impl.jac` |
| State, a form, errors, sign-in on a page | `pages/impl/index.impl.jac` |
| Tests | `svc.test.jac` |

`Request` has `method`, `path`, `query` (text after `?`), `headers` (lowercase names), `body` (bytes), `client`.
`Response` takes `status=200`, `ctype="application/json"`, `body=b""`, `headers={}`, `events=None`.

## The loop

```sh
neojac fmt --fix .      # run after writing: it moves bodies to impl/ and removes comments
neojac check            # prints nothing when right; fix the first error first
neojac test
neojac run web_app      # builds what changed, serves 127.0.0.1:8000, data in .jac/data/web_app
HOST=0.0.0.0 PORT=8080 ./start.sh     # builds and serves, data in ./data
```

- After `fmt --fix`, the body lives only in `impl/<module>.impl.jac`. Edit it there, and never delete that file.
- `neojac docs E1234` explains a code. `neojac docs <word>` finds a page; print a part of a long one with `sed -n`.
- Use the plain build, also for the finished app. `RELEASE=1 ./start.sh` optimizes it, and takes 2 to 3 minutes for each change.
- Stop the server by the process id you kept. `pkill -f` also matches your own shell.

## Jac is not Python

- Statements end with `;`, blocks use `{ }`, tuples unpack with parentheses: `for (k, v) in d.items() { }`.
- No `()` on a declaration without parameters: `def posts -> list[PostView];`. Calls keep them.
- No comments. Each module opens with one docstring of at most 120 characters. A function that returns nothing has no `->`.
- Data types are `obj` with `has` fields. Module variables are `glob`; functions assign them without `global`.
- A local keeps its first type: `best: PostView | None = None;`.
- A lambda is typed: `lambda (p: PostView) -> int { p.n }`.
- Reserved, so not usable as names: `list`, `type`, `node`, `edge`, `root`, `entry`, `exit`, `test`, `match`, `case`, `default`, `report`, `visit`,
  `skip`, `wait`, `set`, `by`. Pick another word, or put a backtick before it.

## The server

- Each call has its own thread, at most 256 at once, and an open stream holds one. One thread runs Jac at a time.
- `root` is the signed-in caller's own data; `root.shared` belongs to everyone. `caller()` is the caller's name, `""` for no one.
- Signing up or in takes about 4 s on a `neojac run` build, because the password is hashed. It is not a fault: let tests wait for it.
- A stream must yield now and then even with no news, or the server cannot tell that its client has gone.
- `sqlite3`, `hashlib`, `json`, `threading` and most of Python's standard library are there.

## The page

- Browser globals are plain names (`fetch`, `localStorage`, `setTimeout`). Construct with `new(URLSearchParams, "a=1")`.
- JavaScript's `undefined` is `None`, but `null` is `JsNull` (`import from js { JsNull }`): test `x is None or x is JsNull`.
- `decode[T](value)`, imported `from stdjac`, turns parsed JSON into an object of your type.
- Every server call is awaited. In a callback that cannot wait: `asyncio.create_task(f(x))`.
- Assign state, never change it in place: `items = items + [x];`.
- The `dom` library uses HTML's names: `class`, `for`, `onInput`, `onClick`.
