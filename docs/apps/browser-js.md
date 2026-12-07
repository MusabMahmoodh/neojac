---
description: JavaScript from a browser space - the browser's globals by name, making a JavaScript object and an array, what a dict and a list become as they cross, the numbers JavaScript gives, exporting to window, constructing with new, awaiting a promise, sleeping, running an async function from a callback with js_promise, a frame loop, keys, timers, and None, JsNull and undefined.
keywords: JavaScript object, plain object, Object.fromEntries, js_set_item, window.game, globalThis, Promise, fetch, setTimeout, setInterval, sleep, requestAnimationFrame, frame loop, addEventListener, keydown, undefined
---
# JavaScript in a browser space

A browser space's modules run as JavaScript, in the page. This page gathers what a module there
writes to use the browser: its globals, its objects and arrays, numbers, promises, a frame loop
and input. [Values both ways](../interop/npm.md#jacs-values-in-javascript) is the full table of
crossings, and [Hosts](hosts.md) says what each host provides.

## The browser's names

A browser space's module reads the browser's globals by name, with no import, typed from the
browser's declarations ([Components](components.md)): `window`, `document`, `fetch`,
`setTimeout`, `setInterval`, `requestAnimationFrame`, `performance`, `Object`, `JSON`, `Math`,
`Promise`, `URLSearchParams`, `Float32Array`. `globalThis.Object` and `Object` are the same.
Hold what they give as `any`.

The standard library's `math` is the native runtime's, and a browser space refuses its
functions where they are used (E1540, `'floor' of math needs the native runtime's own
definitions, which a browser space does not provide`). JavaScript's `Math` is there instead:
`Math.floor(x)`, `Math.hypot(a, b)`, `Math.PI`.

`js` is imported: `import from js { js_set_item, js_array, js_promise, JsNull }`.

## Objects and arrays

<!-- example: not checked: a module of a browser space -->
```jac
import from js { js_set_item, js_array }

def shapes -> any {
    o: any = Object.fromEntries([("a", 1), ("b", "x")]);
    o.c = 2;
    p: any = new(Object);
    js_set_item(p, "a", 1);
    xs: any = js_array([1, 2, 3]);
    xs.push(4);
    return o;
}
```

- **A JavaScript object** is `Object.fromEntries` of a list of pairs, or `new(Object)` with
  `js_set_item(o, key, value)` for each property. A property is set as an attribute too,
  `o.c = 2;`.
- **A JavaScript array** that stays one is `js_array(items)`. A Jac list crosses as a new array
  each time; `js_array`'s crosses as itself, so `push` changes it.
- **`new(ctor, ...)`** constructs: `new(URLSearchParams, window.location.search)`,
  `new(Float32Array, 4)`.

## What a dict and a list become

| Where the Jac value goes | A `dict` | A `list` |
|---|---|---|
| An argument of a JavaScript function: `fetch(path, {"method": "POST"})`, `JSON.stringify({"a": 1})` | A plain object, each nested value made the same way | An array |
| What a Jac function JavaScript calls returns | A plain object | An array |
| A property of a JavaScript object, `window` or one made in Jac: `js_set_item(o, "d", {"a": 1})`, or `o.d = {"a": 1};` | The Jac `Dict` itself: no own properties, and `JSON.stringify` gives `"{}"` | An array |
| A prop of a component | The `dict`, as Jac has it ([Components](components.md)) | The `list` |

So a dict that a script reads from a property is made a JavaScript object first:
`js_set_item(window, "state", Object.fromEntries([("score", 3)]))`. Or the property is a function
that returns the dict, `js_set_item(window, "state", lambda -> dict[str, any] { return {"score": 3}; })`,
which a script calls as `window.state()`.

## Numbers

A whole JavaScript number is an `int` in Jac, and one with a fraction a `float`
([Values both ways](../interop/npm.md#javascripts-values-in-jac)): `Math.floor(2.7)` is the `int`
`2`, and `Math.hypot(3.0, 4.0)` the `int` `5`. `Math.random()` and the time
`requestAnimationFrame` gives are `float`s. Where a `float` is wanted from such a call, write
`float(...)`.

## Exporting to `window`

A test or a script outside the page reaches it through `window`. Give it an object of functions:

<!-- example: not checked: a module of a browser space -->
```jac
import from js { js_set_item }

def export(start: Callable[[], None], score: Callable[[], int]) {
    api: list[tuple[str, any]] = [
        ("start", start),
        ("score", score),
        ("state", lambda -> dict[str, any] { return {"score": score(), "running": True}; }),
    ];
    js_set_item(window, "game", Object.fromEntries(api));
}
```

`window.game.state()` then gives a plain object, `{score: 3, running: true}`.

## Promises

<!-- example: not checked: a module of a browser space -->
```jac
import from js { js_set_item, js_promise }

async def mark(key: str) {
    r: any = await fetch("/healthz");
    await new(Promise, lambda (done: any) { setTimeout(done, 30); });
    js_set_item(window, key, r.status);
}

def later {
    setTimeout(lambda { js_promise(mark("checked")); }, 10);
}
```

- **A JavaScript promise is awaited** like a coroutine: `r: any = await fetch(path);`.
- **A sleep** is a promise that `setTimeout` resolves:
  `await new(Promise, lambda (done: any) { setTimeout(done, ms); });`.
- **An `async def` given to JavaScript as a function** runs when JavaScript calls it:
  `window.addEventListener("keydown", on_key)` with `async def on_key(e: any)`.
- **An `async def` called from Jac code** only makes a coroutine, which runs where it is
  awaited. In a callback, which awaits nothing, `js_promise(f(x))` gives it to JavaScript, which
  runs it. A statement that drops the coroutine is E1278 where the callee's type says it makes
  one: an `async def` by its name, or a field declared
  `Callable[[int], Coroutine[any, any, None]]`. A callee typed `any` (`on_over: any`) is not
  reported, and the call does nothing: declare the callback's type, or write
  `js_promise(self.on_over(score));`.

## A frame loop, keys and timers

<!-- example: not checked: a module of a browser space -->
```jac
def run(step: Callable[[float], None], draw: Callable[[], None]) {
    def frame(ts: any) {
        step(ts);
        draw();
        requestAnimationFrame(frame);
    }
    window.addEventListener("keydown", lambda (e: any) {
        if e.key == "ArrowUp" {
            e.preventDefault();
        }
    });
    setInterval(lambda { step(performance.now()); }, 20);
    requestAnimationFrame(frame);
}
```

`requestAnimationFrame` calls `frame` with the browser's timestamp, a `float`. A nested `def`
keeps what it closes over from call to call. A canvas's context is `cv.getContext("2d")`, on
the element a `Ref` holds ([Components](components.md)).

## `None`, `JsNull` and `undefined`

| JavaScript | Jac |
|---|---|
| `undefined`, and a property that is not there (`window.nothing`) | `None` |
| `null`: `JSON.parse("null")`, `document.getElementById(id)` of no element | `JsNull`, not `None` |

A value that may be either is tested with `x is None or x is JsNull`
([Porting JavaScript](../interop/port-javascript.md)).
