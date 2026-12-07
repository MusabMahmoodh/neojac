# web_app

The smallest app with a server and a page: a native `api` space that serves a `/healthz` route
and two endpoints for a signed-in caller, and a browser `site` space whose page signs the caller
in, shows their count and draws on a canvas each frame. Sign-in is `auth`'s default plugin,
`accounts`, which needs no setting. Each body is in its impl annex, as `neojac fmt --fix` lays it
out, and `neojac check` reports nothing.

## Run it

```sh
neojac check                          # nothing to report
neojac run web_app                    # builds what changed, serves 127.0.0.1:8000, keeps data in .jac/data/web_app
HOST=0.0.0.0 PORT=8080 ./start.sh     # a release build, its data in ./data (DATA= to move it)
```

A session over HTTP, with what each call answers:

```sh
curl -X POST http://127.0.0.1:8000/__jac/auth/register -d '{"username": "amy", "password": "longenough"}'
# {"ok": true, "data": {"user": "amy", "token": "<64 hex digits>", "name": ""}}
curl -X POST http://127.0.0.1:8000/__jac/call/api/svc/bump -H "Authorization: Bearer <token>" -d '{"args": {}}'
# {"ok": true, "data": 1}, then 2
curl -X POST http://127.0.0.1:8000/__jac/call/api/svc/bump -d '{"args": {}}'
# {"ok": false, "kind": "rejected", "detail": "This needs a signed-in caller."}
```

## What is where

| File | What it holds |
|---|---|
| `archwire.jac` | The two spaces, the app that runs `api` and serves `site`, and the wire of `bump` and `my_count` into the page |
| `svc.jac`, `impl/svc.impl.jac` | `healthz`, a `@restspec` route anyone may call; `my_count` and `bump`, `:prot`, on each caller's own `Counter` under their `root`; `counter`, untagged and wired to no other space, so no endpoint |
| `pages/index.jac`, `pages/impl/index.impl.jac` | The page: `sign_in()` and `sign_out()`, the crossings to `bump` and `my_count` (a `RemoteRejected` from an ended session signs the page out), a frame loop on a canvas `Ref`, cancelled as the page goes |
| `jac.toml` | The `dom` ui plugin, which needs no npm package, and the page's document |
| `start.sh` | `neojac build` with `--release`, then the program, listening on `HOST` and `PORT` |

`bump` reads a node and writes it with no wait between, so it needs no lock: a call gives way to
another only where it waits. While no one is signed in, the browser's console shows one 401, the
runtime asking who is.

## Starting an app from it

Copy the directory, then give the app its name in `jac.toml` (`name`), in `archwire.jac` (`app`)
and in `start.sh` (`APP`). `neojac run <name>` and `JAC_<NAME>_LISTEN` follow it. `building-an-app`
and `pages-and-components` explain each part.
