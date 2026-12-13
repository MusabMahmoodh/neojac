---
description: raylib, the library a program's window is - windows, drawing, input, images, textures and sound from one import, with no declaration and nothing to install, as a desktop program and as a page from the same source; how its C types are written in Jac, and what a page has of it.
keywords: raylib, window, game, InitWindow, WindowShouldClose, BeginDrawing, EndDrawing, ClearBackground, DrawRectangle, DrawText, DrawTexture, IsKeyDown, IsKeyPressed, GetFrameTime, SetTargetFPS, Color, RAYWHITE, Vector2, Rectangle, Texture2D, Camera2D, raymath, rlgl, WebGL, game loop, 2D, 3D, sprite, sound
---
# raylib

`raylib` is [raylib](https://www.raylib.com) 6.0, a C library for windows, drawing, input and
sound, as a module of the library. A program imports what it uses and declares nothing: neojac
reads raylib's own headers, and links raylib into the program.

<!-- example: not checked: it opens a window -->
```jac
import from raylib {
    BeginDrawing,
    ClearBackground,
    CloseWindow,
    DARKGRAY,
    DrawRectangleRec,
    DrawText,
    EndDrawing,
    GetFrameTime,
    InitWindow,
    IsKeyDown,
    KEY_LEFT,
    KEY_RIGHT,
    RAYWHITE,
    RED,
    Rectangle,
    SetTargetFPS,
    WindowShouldClose,
}

with entry {
    InitWindow(800, 450, "hopper");
    SetTargetFPS(60);
    player = Rectangle(x=384, y=352, width=32, height=48);
    while not WindowShouldClose() {
        dt = GetFrameTime();
        if IsKeyDown(KEY_RIGHT) {
            player.x += 240.0 * dt;
        }
        if IsKeyDown(KEY_LEFT) {
            player.x -= 240.0 * dt;
        }
        BeginDrawing();
        ClearBackground(RAYWHITE);
        DrawRectangleRec(player, RED);
        DrawText("left and right move", 10, 10, 20, DARKGRAY);
        EndDrawing();
    }
    CloseWindow();
}
```

```sh
neojac run main.jac
```

The names are raylib's own, so its [cheatsheet](https://www.raylib.com/cheatsheet/cheatsheet.html)
is the reference for what each function does. This page says how they are written in Jac, and
what differs where the window is a page.

## What the module has

| Of raylib | In Jac |
|---|---|
| Every function of `raylib.h` | A function: `InitWindow(800, 450, "hopper")` |
| `raymath.h`: vectors, matrices, quaternions, easing | Functions too: `Vector2Add(a, b)`, `Lerp(a, b, t)` |
| `rlgl.h`: the drawing layer under raylib | Functions too: `rlPushMatrix()` |
| A record: `Vector2`, `Rectangle`, `Color`, `Texture`, `Camera2D`, ... | A record made by keyword, fields left out zero: `Vector2(x=1.0, y=2.0)` |
| A record's other name: `Texture2D`, `RenderTexture2D`, `TextureCubemap`, `Camera`, `Quaternion` | The same record |
| A color: `RAYWHITE`, `RED`, `DARKGRAY`, ... | A `Color` |
| A number: `PI`, `DEG2RAD`, `RAD2DEG`, `EPSILON` | An `f32` |
| An enum's constant: `KEY_RIGHT`, `MOUSE_BUTTON_LEFT`, `FLAG_WINDOW_RESIZABLE`, `LOG_WARNING` | An `int`, given where the function takes one |

To see what a function takes, import its name and ask for it where it stands, by line and
column:

```sh
neojac query hover main.jac:9:5
```

```text
(function) def DrawText(text: str | bytes | bytearray | ptr[i8] | None, posX: i32, posY: i32, fontSize: i32, color: Color) -> None
```

A name raylib has none of is E1145. How C declarations become Jac in general is in
[C modules](../interop/c-modules.md#what-jac-binds-from-the-headers).

## Its types in Jac

- **An `int` parameter takes an integer** and a `float` parameter a number of either kind:
  `DrawCircle(400, 225, 30, RED)`.
- **A record's `float` fields are `f32`**, raylib's own width, and Jac's `float` is 64 bits.
  The two meet with nothing written: an `f32` widens to a `float` it meets
  ([Narrow floats](../language/numbers-floats.md#a-narrower-float-widens)), and a `float` given
  to a raylib function or assigned to a record's field is rounded to `f32` by itself. So a
  program keeps its own numbers `float`:

  ```jac
  import from raylib { Rectangle }

  def moved(box: Rectangle, speed: float, dt: float) -> Rectangle {
      return Rectangle(x=box.x + speed * dt, y=box.y, width=box.width, height=box.height);
  }

  with entry {
      print(moved(Rectangle(x=10, y=0, width=4, height=4), 240.0, 0.5).x);
  }
  ```

  ```text
  130.0
  ```

- **A `const char *` parameter takes a `str`**, an f-string among them:
  `DrawText(f"score {score}", 10, 10, 20, DARKGRAY)`.
- **A pointer parameter takes a variable's address, or `None` for C's `NULL`.** One raylib
  writes through takes the variable lent with `&mut`:
  `ImageDrawRectangle(&mut image, 2, 1, 3, 2, RED)`, `UpdateCamera(&mut camera, CAMERA_ORBITAL)`.
  One it only reads through (a `const` pointer) takes `&` as well, a `const void *` of a variable
  of any plain type: `SetShaderValue(shader, at, &level, SHADER_UNIFORM_FLOAT)` with
  `level: f32`, and `LoadFontEx(path, 32, None, 0)` for no list of code points. Hover says which
  a parameter is: `ptr[Camera3D] | None` is written through, `ptr[i32] | &i32 | None` only read.
- **A record is a value.** Assigning one copies it, as C does; a program's own `obj` may hold
  them as fields. `print` takes a record's fields, not the record (E5090).
- **What raylib loads is unloaded by the program**: `UnloadTexture`, `UnloadImage`,
  `UnloadSound`. Nothing of raylib's is freed for it.

## Without a window

Images, colors, raymath and random numbers need no window, so a program can use them where
there is no display, a test among them:

```jac
import from raylib {
    ColorToInt,
    GenImageColor,
    GetImageColor,
    ImageDrawRectangle,
    RAYWHITE,
    RED,
    UnloadImage,
    Vector2,
    Vector2Add,
}

with entry {
    image = GenImageColor(8, 4, RAYWHITE);
    ImageDrawRectangle(&mut image, 2, 1, 3, 2, RED);
    inside = GetImageColor(image, 3, 1);
    outside = GetImageColor(image, 0, 0);
    print(image.width, image.height, inside.r, inside.g, inside.b, outside.r);
    moved = Vector2Add(Vector2(x=1.0, y=2.0), Vector2(x=0.5, y=0.25));
    print(moved.x, moved.y);
    UnloadImage(image);
}
```

```text
8 4 230 41 55 245
1.5 2.25
```

Drawing, textures, fonts and text measuring need the window `InitWindow` opens.

## A desktop program and a page

One module is both, as two spaces of a project that each name it as their `entry`
([Hosts](../apps/hosts.md#a-program-in-a-page), `neojac docs wasm`). In the project, `main.jac`
opens with a docstring that says what it is, as every module of a project does
(`"""The hopper: a rectangle the arrow keys move."""`), and `archwire.jac` is:

<!-- example: not checked: an archwire is one file of a project -->
```jac
graph layers {
    main;
}

graph spaces {
    space desktop: native { entry main; }
    space web: wasm { entry main; }

    app game { run desktop; }
    app page { serve web; }
}
```

```sh
neojac run game       # a window
neojac dev page       # a page whose canvas is the window, rebuilt as the source changes
neojac build          # both, in dist/
```

The loop is written once. `while not WindowShouldClose() { ... }` runs as it is in the page,
where `EndDrawing` waits for the page's next frame.

| | The desktop program | The page |
|---|---|---|
| The window | The system's, drawn with OpenGL 3.3 | A canvas, drawn with WebGL 2 |
| What it needs to run | macOS, Windows, or Linux with X11 and OpenGL, which it loads as it starts | A browser with WebGL 2. Where the browser cannot suspend a WebAssembly module (Safari, a desktop app's web view), the page takes the module built to [pause itself](../apps/hosts.md#what-a-wasm-space-takes-from-its-page) |
| Files | The machine's, from the directory it is started in | The ones `jac.toml` lists for the space: `[spaces.web]` with `files = ["assets"]`. What the program writes is kept in the page's memory, and is gone when the page is loaded again |
| Touches and gestures | The mouse, as one touch | The canvas's touches, the first of them also the mouse |
| `FLAG_WINDOW_HIGHDPI` | The display's pixels, where it has more than one to each of the window's | The same, by the browser's device pixel ratio, which it follows as the page is zoomed or moved to another screen |
| The clipboard | There | The browser's, where it lets the page have it |
| Dropped files | There | Dropped on the canvas, under `/dropped/` |
| `GetKeyName` | The key's name under the keyboard's layout | The same, in a browser that has a map of the layout (Chrome, Edge); `""` in one that has none (Firefox, Safari) |
| Gamepads | There | The ones the browser shows the page: each once a button of it has been pressed |
| Monitors | There | Not there |

So that one program is right in both, list the files it opens for the page's space
([A program in a page](../apps/hosts.md#a-program-in-a-page)), or draw with shapes and text and
make images in code (`GenImageColor`, `ImageDrawRectangle`, `LoadTextureFromImage`), and keep
what the game is (its
rules, its level, what moves) in modules that import nothing of raylib, where a test reaches
them. What a page has of the window, option by option, is in
[Hosts](../apps/hosts.md#a-program-in-a-page).

## What goes wrong

| Seen | Cause |
|---|---|
| E1145, `module 'raylib' has no '...'` | The name is not raylib 6.0's, or it is a macro that is no constant: `GetMouseRay` is a macro for `GetScreenToWorldRay`, which is the name to import |
| E1001, `expected f32, found float` | A variable annotated `f32` was given a `float`: narrowing is written, `f32(...)` |
| E1328, `borrows mutably; lend it with &mut` | `&x` was lent to a pointer the function writes through: `UpdateCamera(&mut camera, CAMERA_ORBITAL)` |
| The window opens and closes at once | The loop's condition is false at the start: `WindowShouldClose()` is true only after the user closes the window or presses Escape |
| A key is seen held and never pressed | `IsKeyPressed` is true for one frame, the first the key is down in: test it once a frame, in the loop |
| The page says `this browser cannot suspend a WebAssembly module ... nor was the space built to pause itself` | The page was built by an older neojac, and the browser has no JavaScript Promise Integration (Safari, a desktop app's web view). Built again, the page has a module that [pauses itself](../apps/hosts.md#what-a-wasm-space-takes-from-its-page) there |
| The page stops at `GetClipboardText` | The browser is asking its user whether the page may read the clipboard, and the program waits for their answer |
| A texture loads in the window and not in the page | Its file is not listed for the page's space: `[spaces.<space>] files` in `jac.toml` |
| Lines beginning `INFO:` on the output | raylib's own log: `SetTraceLogLevel(LOG_WARNING)` before `InitWindow` keeps the warnings alone |

## See also

- [C modules](../interop/c-modules.md): how a C library's headers become Jac, which is how this
  module is made.
- [Hosts](../apps/hosts.md#wasm): wasm spaces, their page and its host.
- [The archwire](../apps/archwire.md): spaces and apps.
