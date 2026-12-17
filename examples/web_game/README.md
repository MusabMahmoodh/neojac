# web_game

A browser game with a server: blocks fall, the arrow keys move the player out of their way, and
each block that passes scores one. The page draws on a canvas each frame, plays a sound as a game
ends, takes its seed from the URL and gives tests `window.game`. A signed-in player's best is
kept on the server, and the board shows the best ten. It is the skill `building-a-web-game` as one
app. Each body is in its impl annex, as `neojac fmt --fix` lays it out, and `neojac check`
reports nothing.

## Run it

```sh
neojac check                          # nothing to report
neojac run web_game                   # builds what changed, serves 127.0.0.1:8000, keeps data in .jac/data/web_game
HOST=0.0.0.0 PORT=8080 ./start.sh     # builds and serves, its data in ./data (DATA= moves it, RELEASE=1 optimizes)
```

Open `http://127.0.0.1:8000/?seed=7` for the same game each time, or `/` for a random one.

A session over HTTP, with what each call answers:

```sh
curl -X POST http://127.0.0.1:8000/__jac/auth/register -d '{"username": "amy", "password": "longenough"}'
# {"ok": true, "data": {"user": "amy", "token": "<64 hex digits>", "name": ""}}
curl -X POST http://127.0.0.1:8000/__jac/call/api/svc/submit -H "Authorization: Bearer <token>" -d '{"args": {"name": "amy", "score": 5}}'
# {"ok": true, "data": 5}; a lower score later still answers 5, the best
curl -X POST http://127.0.0.1:8000/__jac/call/api/svc/board -d '{"args": {}}'
# {"ok": true, "data": [{"name": "amy", "score": 5}]}
```

## What is where

| File | What it holds |
|---|---|
| `archwire.jac` | The two spaces, the app that runs `api` and serves `site`, the wire of `Row`, `board` and `submit` into the page, and of `World` and `fresh` from the rules |
| `svc.jac`, `impl/svc.impl.jac` | `healthz`, a `@restspec` route; `submit`, `:prot`, keeps the caller's best in a `Best` node under their own `root`; `board`, `:pub`, reads every player's `Best` through `allroots()` |
| `play.jac`, `impl/play.impl.jac` | The rules: `World` with `advance(left, right, dt)` and its own random numbers from a seed. No DOM, so one seed puts the same blocks in the same places |
| `pages/index.jac`, `pages/impl/index.impl.jac` | The page: the frame loop, the held keys, the sound, `window.game`, sign-in, and the board |
| `jac.toml` | The `dom` ui plugin, which needs no npm package, and the page's document |
| `start.sh` | `neojac build`, with `--release` under `RELEASE=1`, then the program, listening on `HOST` and `PORT` |

`board` reads every player's best on each call, which is right for a small game; for thousands
of players keep a ranked list under `root.shared` that `submit` updates. The score is the
browser's claim, and the name the player's display name: a game where they matter checks the
score on the server. While no one is signed in, the browser's console shows a 401 as the page
loads, the runtime asking who is.

## Starting a game from it

Copy the directory, then give the app its name in `jac.toml` (`name`), in `archwire.jac` (`app`)
and in `start.sh` (`APP`). Replace `play` with your game's rules and `draw` with its drawing.
