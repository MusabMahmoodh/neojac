---
description: The browser from a browser space - its globals by name, constructing with new, what a dict, a list, an object and a function become where they are handed to it, what it gives taken as a typed object with decode or as a dict or a list, exporting to window, math and numbers, awaiting a promise, sleeping and starting a coroutine from a callback with asyncio, a frame loop and listeners as an effect, and None, JsNull and undefined.
keywords: window.game, globalThis, plain object, JSON.stringify, setTimeout, setInterval, sleep in a page, requestAnimationFrame, frame loop, addEventListener, removeEventListener, keydown, undefined, Math
---
# JavaScript in a browser space

A browser space's modules run in the page. The browser is a library such a module calls: its
globals are names, what a module hands it is made JavaScript's where it is handed over, and
what it gives is taken as a type where it arrives. The module's own values stay Jac's, as on
every host: an object is of its class, a `dict` is a `dict`, numbers are the language's and
`math`'s, and waiting is `await` and `asyncio`.

[Values both ways](../interop/npm.md#jacs-values-in-javascript) is the full table of what
crosses, and [Hosts](hosts.md) says what each host provides.

## The browser's names

A browser space's module reads the browser's globals by name, with no import, typed from the
browser's declarations ([Components](components.md#calling-javascript)): `window`, `document`,
`fetch`, `setTimeout`, `setInterval`, `requestAnimationFrame`, `performance`, `localStorage`,
`JSON`, `URLSearchParams`, `Float32Array`. Hold what they give as `any`.

`new(ctor, ...)` is JavaScript's `new`: `new(URLSearchParams, window.location.search)`,
`new(Float32Array, 4)`.

## What is handed to the browser

A Jac value handed to JavaScript becomes JavaScript's there:

| Jac | JavaScript |
|---|---|
| An object of a class | Itself: its fields are its properties, and it comes back the same object |
| A `dict` | A plain object, each value made the same way |
| A `list` | An array, each item made the same way |
| A function or a lambda | A function JavaScript calls |
| `None` | `undefined` |
| `JsNull` | `null` |

That holds wherever the value is handed over: as an argument, as what a function JavaScript
calls returns, and as what is stored on one of JavaScript's objects.

<!-- example: not checked: a module of a browser space -->
```jac
async def save(score: int) -> int {
    window.state = {"score": score, "tags": ["new", "best"]};
    r: any = await fetch(
        "/api/save", {"method": "POST", "body": JSON.stringify({"score": score})}
    );
    return r.status;
}
```

`window.state` is then `{score: 3, tags: ["new", "best"]}` to a script, and `fetch` is given an
object of options.

- **A dict or a list handed over is a copy.** A change to the dict afterwards is not seen in the
  object JavaScript holds; store it again. An object of a class is not copied: JavaScript reads
  and sets the fields of the one the module holds.
- **Between Jac and Jac nothing is handed over.** A component's props, a function's arguments
  and an object's fields keep their Jac types ([Components](components.md#props)).
- **An array JavaScript gave is JavaScript's own.** Held as `any`, it is the same array each
  time it goes back, and what is put into it (`xs.push(d)`, `xs.append(d)`, `xs[0] = d`) is
  handed over as above. `js_array(items)`, of `js`, makes such an array of a list's items; a
  list itself is handed over as a new array each time. Declared a `list[...]`, it is copied into
  a list of Jac's ([below](#what-the-browser-gives)): hold it as `any` for as long as JavaScript
  keeps it.

## What the browser gives

What JavaScript gives is held as `any`: the value JavaScript holds, its properties read by name
(`r.status`, `e.key`). Where it is data, take it as a type where it arrives, and the rest of the
module is checked against that type:

| Taken as | What JavaScript's value becomes |
|---|---|
| `decode[T](v)` | An object of the class `T`: each field checked and converted by its type |
| `dict[str, T]`, `dict[str, any]` | A dict: a copy of a plain object's own properties, made deeply |
| `list[T]`, `list[any]` | A list: a copy of an array's items, made deeply |
| `int`, `float`, `str`, `bool` | The value |
| `any` | The value itself, JavaScript's |

<!-- example: not checked: a module of a browser space -->
```jac
import from stdjac { decode }

obj Player {
    has name: str,
        score: int = 0,
        tags: list[str] = [];
}

async def load(id: str) -> Player {
    r: any = await fetch(f"/api/players/{id}");
    return decode[Player](await r.json());
}

async def scores -> dict[str, int] {
    r: any = await fetch("/api/scores");
    table: dict[str, int] = await r.json();
    return table;
}
```

`load` gives a `Player`: `p.score + 1` is checked, and `p.scroe` is an error where it is
written.

- **What does not fit is an error where it is taken.** `decode` raises `CodecError`, which names
  the field (`.score: expected an int, got 'high'`); a `dict`, a `list` or a scalar annotation
  raises `TypeError` (`expected int, found str`).
- **`decode` is what makes an object of a class.** A plain object is not one: `p: Player = v` of
  what JavaScript gave is a `TypeError`, as it is of a dict on every host.
- **The copy is the module's own.** JavaScript does not see a change to it. Hand it back, or
  hold the value as `any`, to change what JavaScript holds.
- **The way out is the object itself, or `encode(p)`** (of `stdjac`): a dict of its fields,
  where plain data is wanted. `JSON.stringify` writes either.

## Exporting to `window`

A test or a script outside the page reaches it through `window`. Give it a dict of functions:

<!-- example: not checked: a module of a browser space -->
```jac
def export(start: Callable[[], None], score: Callable[[], int]) {
    window.game = {
        "start": start,
        "score": score,
        "state": lambda -> dict[str, any] { return {"score": score(), "running": True}; }
    };
}
```

`window.game.start()` calls `start`, and `window.game.state()` gives a plain object,
`{score: 3, running: true}`. An `async def` among them gives the script a promise.

## Numbers and `math`

Arithmetic is the language's on every host: the operators, `round`, `int`, `abs`, `min`, `max`
and [`math`](../library/math.md). Each gives what it gives natively, with its type:
`math.floor(2.7)` is the `int` `2`, and `math.hypot(3.0, 4.0)` the `float` `5.0`.

<!-- example: not checked: a module of a browser space -->
```jac
import math;

def cell_of(x: float, y: float, size: float) -> tuple[int, int] {
    return (math.floor(x / size), math.floor(y / size));
}

def roll -> int {
    return int(Math.random() * 6) + 1;
}
```

- **What a JavaScript host's `math` lacks** is in [Hosts](hosts.md#node): `erf`, `erfc`, `fma`,
  `prod` and `sumprod`, each E1540 where it is used.
- **`random` and `time` are the native runtime's** (E1540). Use the browser's own:
  `Math.random()`, `Date.now()`, `performance.now()`.
- **A number JavaScript gives is an `int` when it is whole**, and a `float` otherwise
  ([Values both ways](../interop/npm.md#javascripts-values-in-jac)): held as `any`,
  `JSON.parse("5")` prints `5`. Declare what it is where a float is meant:
  `now: float = performance.now();`.

## Promises and `asyncio`

<!-- example: not checked: a module of a browser space -->
```jac
import asyncio;

async def mark(key: str) -> int {
    r: any = await fetch("/healthz");
    await asyncio.sleep(0.03);
    localStorage.setItem(key, str(r.status));
    return r.status;
}

async def both -> list[int] {
    return await asyncio.gather(mark("first"), mark("second"));
}

def later {
    setTimeout(lambda { asyncio.create_task(mark("checked")); }, 10);
}
```

- **A JavaScript promise is awaited** like a coroutine: `r: any = await fetch(path);`.
- **A sleep** is `await asyncio.sleep(seconds);`.
- **Several at once** are `await asyncio.gather(a(), b())`, which gives their results in order.
- **An `async def` given to JavaScript as a function** runs when JavaScript calls it:
  `window.addEventListener("keydown", on_key)` with `async def on_key(e: any)`.
- **An `async def` called from Jac code** only makes a coroutine, which runs where it is
  awaited. In a callback, which awaits nothing, `asyncio.create_task(f(x))` starts it; what it
  gives can be awaited later. A statement that drops the coroutine is E1278
  ([Async](../language/async.md)) where the callee's type says it makes one: an `async def` by
  its name, or a field declared `Callable[[int], Coroutine[any, any, None]]`. A callee typed
  `any` is not reported, and the call does nothing: declare the callback's type.

A JavaScript host's `asyncio` is `sleep`, `create_task` and `gather`; the page's own event loop
runs them. `asyncio.run` and the rest are E1540 there ([Hosts](hosts.md#node)): a module's code
awaits directly ([Async](../language/async.md#module-code-that-awaits)).

## A frame loop, keys and timers

What listens or runs on the page is started by an effect and stopped by its exit
([Components](components.md#effects)), with what must be handed back kept in a `Ref`:

<!-- example: not checked: a component is a module of a browser space, with JSX -->
```jac
def Game -> JsxElement {
    has seconds: int = 0;
    has frame: Ref[any] = Ref(None);
    has keys: Ref[any] = Ref(None);

    can with entry {
        def step(ts: float) {
            seconds = int(ts / 1000);
            frame.current = requestAnimationFrame(step);
        }
        keys.current = lambda (e: any) {
            if e.key == "ArrowUp" {
                e.preventDefault();
            }
        };
        window.addEventListener("keydown", keys.current);
        frame.current = requestAnimationFrame(step);
    }

    can with exit {
        cancelAnimationFrame(frame.current);
        window.removeEventListener("keydown", keys.current);
    }

    return <p>{seconds}</p>;
}
```

`requestAnimationFrame` calls `step` with the browser's timestamp. A function is one JavaScript
value for as long as JavaScript holds it, so `removeEventListener` removes the listener
`addEventListener` added. A timer is the same shape: `setInterval` in the entry, `clearInterval`
in the exit. A canvas's context is `cv.getContext("2d")`, on the element a `Ref` holds.

## `None`, `JsNull` and `undefined`

| JavaScript | Jac |
|---|---|
| `undefined` | `None` |
| `null`: `JSON.parse("null")`, `document.getElementById(id)` of no element | `JsNull`, of `js` (`import from js { JsNull }`), not `None` |

A value that may be either is tested with `x is None or x is JsNull`. A property an object
lacks is an `AttributeError`, as an attribute any object lacks is: `getattr(o, "key", None)`
gives `None` in its place.

## Code that came from JavaScript

[The `js` module](../interop/npm.md#javascripts-own-operators-the-js-module) holds JavaScript's
own operators and conversions (`js_truthy`, `js_item`, `js_set_item`, `js_promise`, ...), for
code `neojac port` wrote from JavaScript, which keeps JavaScript's meaning
([Porting JavaScript](../interop/port-javascript.md)). A module written in Jac has no use for
them beyond `JsNull` and `js_array`.
