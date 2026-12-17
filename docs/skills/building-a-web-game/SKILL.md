---
name: building-a-web-game
description: Use when making a game that is played in a browser tab and draws on a canvas, with a server that keeps accounts, scores or saved state - a browser space with a frame loop, keys and sound, an object on window for tests, sign-in, a leaderboard, and a build served on a host and port. For a raylib game in a window of its own, use building-a-game.
---
# Building a web game

## When to use this

Use it when what is asked for is played in a browser tab and the server keeps something for it:
"a browser game with accounts and a leaderboard", "a canvas drawing app that saves", "a
simulation people can share". The project is an app of two spaces: a browser space that draws and
plays, and a native space that serves its endpoints.

A game in a window of its own, with raylib, desktop and wasm from one `main.jac`: `building-a-game`.
Forms, lists and routes without a canvas: `pages-and-components`. Load `writing-jac` first, and
`building-an-app` for the server's side in depth.

`examples/web_game` (https://github.com/jaseci-labs/neojac/tree/main/examples/web_game; a release
does not carry it) is these steps as one app of about 300 lines. Copy it and rename the app in
`jac.toml`, `archwire.jac` and `start.sh`, or read it beside each step.

## Before you start

```sh
neojac docs apps/browser-js    # the browser from Jac: window, math, asyncio, frames, JsNull
neojac docs apps/pages         # pages, sign_in, @jac/runtime
neojac docs component          # has, effects, Ref
neojac docs apps/data          # root, root.shared, allroots()
```

- **Make an original game.** "Like" a known game means its genre and feel: your own name,
  characters, art and levels.
- **The `dom` ui plugin needs no npm package.** `[spaces.site.ui] plugin = "dom"` in `jac.toml`,
  and the page is checked and built with nothing installed.
- **The browser is a library the page calls.** Its names are there by name in a browser space:
  `window`, `document`, `requestAnimationFrame`, `AudioContext`, `URLSearchParams`. The module's
  own values, numbers and waiting stay Jac's: `math.floor`, `asyncio.sleep`,
  `asyncio.create_task`, and a dict handed to the browser is a plain object there.

## Steps

### 1. Lay out the spaces

| Module | Space | Holds |
|---|---|---|
| `svc` | `api: native` | The server's endpoints and the nodes it keeps |
| `play` | `site: browser` | The game's rules: its state and one `advance(input, dt)`, no DOM |
| `pages/index` | `site: browser` | The page: canvas, loop, keys, sound, sign-in, the board |

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph layers {
    layer service { svc; }
    layer rules { play; }
    layer pages { pages.*; }
}

graph spaces {
    space api: native { svc; }
    space site: browser { play | pages.*; }

    app web_game { run api; serve site; }
}

graph import {
    edge Calls: service --> pages;
    edge Uses: rules --> pages;

    svc ++> pages.index { Row, board, submit }
    play ++> pages.index { World, fresh }
}
```

A type an endpoint returns is wired with it (`Row`), or the page cannot make it (E1182). Add each
name to a wire in the change that first uses it: a name wired and not used is E1146.

### 2. Keep the rules apart from the page

`play` holds an `obj World` with the state as fields and `def advance(left: bool, right: bool,
dt: float)`. It reads no key, draws nothing and calls no browser function, so its numbers are
the same however the page calls it. Give it its own random numbers from a seed, so one seed
plays one game:

<!-- example: not checked: one module of a project -->
```jac
impl World.roll -> int {
    self.seed = (self.seed * 48271) % 2147483647;
    return self.seed;
}
```

A browser's numbers are JavaScript's: keep a product under 2**53, as this one is.

### 3. Draw each frame

The page's effect starts the loop and its exit stops it. State the loop changes every frame
lives in locals the nested functions close over (a one-item list for a value that changes), or
in a `Ref` field, not in `has` state, whose every change updates the page. The game itself is
in `has world: Ref[any]`, so a "play again" button's handler, a function of the page, can
replace it. Make a `Ref` a `has` field: one made as a local in an effect does not load under the
`dom` plugin. `held` and `stop` are step 4's.

<!-- example: not checked: one module of a project -->
```jac
async can with entry {
    ctx: any = cv.current.getContext("2d");
    world.current = fresh(seed_from_url());
    then: list[float] = [-1.0];
    def frame(ts: float) {
        dt = 0.0 if then[0] < 0.0 else min((ts - then[0]) / 1000.0, 0.05);
        then[0] = ts;
        w: World = world.current;
        if not w.over {
            w.advance(held["ArrowLeft"], held["ArrowRight"], dt);
            if w.over {
                asyncio.create_task(finish(w.score));
            }
        }
        draw(ctx, w);
        raf.current = requestAnimationFrame(frame);
    }
    raf.current = requestAnimationFrame(frame);
}

can with exit {
    cancelAnimationFrame(raf.current);
    stop.current.abort();
}
```

`dt` is capped so a tab that was hidden does not move the game a long way in one step.

### 4. Keys

Keep which keys are held in a dict, set on `keydown` and `keyup`, and read it in the frame. An
`AbortController`'s signal removes both listeners at once on exit:

<!-- example: not checked: one module of a project -->
```jac
held: dict[str, bool] = {"ArrowLeft": False, "ArrowRight": False};
def key(e: any, down: bool) {
    if e.key in held {
        e.preventDefault();
        held[e.key] = down;
    }
}
stop.current = new(AbortController);
window.addEventListener("keydown", lambda (e: any) { key(e, True); }, {"signal": stop.current.signal});
window.addEventListener("keyup", lambda (e: any) { key(e, False); }, {"signal": stop.current.signal});
```

### 5. Sound

Web Audio is called as JavaScript is. Make one `AudioContext` and keep it; a browser starts it
only after the player has pressed a key or clicked.

<!-- example: not checked: one module of a project -->
```jac
impl beep(audio: list[any], hz: float) {
    if not audio {
        audio.append(new(AudioContext));
    }
    ac: any = audio[0];
    osc: any = ac.createOscillator();
    vol: any = ac.createGain();
    osc.frequency.value = hz;
    vol.gain.value = 0.05;
    osc.connect(vol);
    vol.connect(ac.destination);
    osc.start();
    osc.stop(ac.currentTime + 0.15);
}
```

### 6. A seed from the URL, and `window.game` for tests

A test opens `/?seed=7` and gets the same blocks in the same places each time; a player with no
seed, or one that is not a small whole number, gets a random one. `get` of a missing parameter is
JavaScript's `null`, which is `JsNull` in Jac, not `None`. `parseInt` of other text is `NaN`, so
the text is tested first.

<!-- example: not checked: one module of a project -->
```jac
impl seed_from_url -> int {
    s: any = new(URLSearchParams, window.location.search).get("seed");
    if s is None or s is JsNull or not new(RegExp, "^[0-9]{1,9}$").test(s) {
        return int(Math.random() * 1000000.0);
    }
    return parseInt(s);
}
```

`random` is the native runtime's (E1540 in a browser space), so the seed comes from the browser's
`Math.random()`. A seed in the URL makes a run repeatable, which the tests use.

Give a test an object of functions on `window`. A dict handed to the browser is a plain object
there, as an argument, a return or a property set on `window`.

<!-- example: not checked: one module of a project -->
```jac
state = lambda -> dict[str, any] {
    return {"score": world[0].score, "over": world[0].over};
};
window.game = {"start": restart, "state": state};
```

A Playwright test then waits for `window.game`, presses keys with `page.keyboard`, and reads
`window.game.state()`. While no one is signed in, the console shows a 401 as the page loads: the runtime
asking who is signed in, not an error of the game.

### 7. Sign-in, and the server from the frame loop

`sign_in()` from `@jac/runtime` shows the sign-in form of the app's `auth` plugin (`accounts`,
which needs no setting) and gives whether the player signed in; `signed_in_as()` gives their
name, or `""`. A crossing is awaited, so it runs in an `async def` of the page. The frame callback
awaits nothing, so it starts the coroutine with `asyncio.create_task`, as a native program would.

<!-- example: not checked: one module of a project -->
```jac
async def finish(score: int) {
    last = score;
    if user == "" {
        return;
    }
    try {
        await submit(user, score);
        rows = await board();
    } except RemoteRejected {
        user = "";
    }
}
```

and in the frame, as the game ends: `asyncio.create_task(finish(w.score));`. `RemoteRejected` is a session
that has ended: the page signs out. A player who signs in after a game ends has its score sent
then: `enter` calls `finish(last)` once `sign_in()` gives `True`.

### 8. A leaderboard every player reads

Each player's best is a node under their own `root`, written by a `:prot` endpoint, so a player
changes only their own row. The name on the row is the one the page sends, the player's
display name: nothing stops two players giving the same one, so the board's rows are keyed by
their place, not their name. The board is a `:pub` endpoint that reads every player's root with
`allroots()` from `stdjac`:

<!-- example: not checked: one module of a project -->
```jac
impl board -> list[Row] {
    rows: list[Row] = [];
    for r in allroots() {
        for b in [r --> [?:Best]] {
            rows.append(Row(name=b.name, score=b.score));
        }
    }
    return sorted(rows, key=lambda (x: Row) -> int { return -x.score; })[:10];
}
```

`board` reads every player's best on each call: for thousands of players, keep a ranked list
under `root.shared` that `submit` updates instead. A score the browser sends is the player's
claim; a game where that matters checks it on the server (replays the seed and the inputs).

### 9. A health route, a build, a host and port

<!-- example: not checked: one module of a project -->
```jac
@restspec(method=HTTPMethod.GET, path="/healthz", envelope=False)
def:pub healthz -> str;
```

`start.sh` builds with `neojac build web_game` and runs the program with
`JAC_WEB_GAME_LISTEN=${HOST}:${PORT}` and `JAC_WEB_GAME_DATA` (the variables follow the app's
name). `RELEASE=1 ./start.sh` builds with `--release`: a faster program, but each build takes minutes,
so leave it for the build you ship. `neojac run web_game` is the loop while you work: it builds what changed and serves
`127.0.0.1:8000`.

## Check, then look

```sh
neojac check                             # quiet when every space is right
neojac fmt --fix .                       # bodies into impl annexes, has fields combined
HOST=127.0.0.1 PORT=8080 ./start.sh      # then open http://127.0.0.1:8080/?seed=7
curl http://127.0.0.1:8080/healthz       # ok
```

## What a correct result looks like

- `neojac check` prints nothing; `/healthz` answers `ok`.
- The canvas draws from the first frame, the arrow keys move the player, and one seed puts the
  same blocks in the same places.
- `window.game.state()` gives a plain object with the score.
- Signed in, the score of a game that ends is on the board; signed out, the game still plays.

## Common mistakes

| Symptom | Cause | Fix |
|---|---|---|
| E1540 on `random` or `time` | The native runtime's modules in a browser space | The browser's own: `Math.random()`, `Date.now()`, `performance.now()` |
| E1278 | An `async def`'s coroutine dropped in a callback | `asyncio.create_task(f(x));` |
| A callback typed `any` never runs | Its coroutine is dropped and nothing reports it | Type it `Callable[[int], Coroutine[any, any, None]]` |
| The page never renders, a 404 for `@jac/lib/jsx.js` | A `Ref(...)` made as a local in an effect | A `has` field of type `Ref[any]` |
| E1182 | A type an endpoint returns is not wired to the page | Add it to the wire: `svc ++> pages.index { Row, board }` |
| E1210 | The page calls an untagged server function | Tag it `:pub` or `:prot` |
| E0013 | A reserved word as a name (`wait`, `entry`, `by`) | Another name, or a backtick before it |

## Where to look things up

- `neojac docs apps/browser-js`: every JavaScript form this skill uses.
- `neojac docs apps/data`: whose `root` a call has, `root.shared`, `allroots()`, when data is written.
- `neojac docs apps/server`: the `accounts` plugin's settings, listening, the data directory.
- `neojac docs crossings`: access tags and how a call fails (`RemoteRejected`).
- `examples/jaclang_org/core/site/game` (https://github.com/jaseci-labs/neojac/tree/main/examples/jaclang_org/core/site/game):
  a WebGL game in a browser space.
