---
description: The webwindow module, which shows pages in windows of the platform's own web view - WKWebView on macOS, WebKitGTK on Linux, WebView2 on Windows - each with the menus the program declares, tells a page what was chosen, keeps where a window was, asks for a directory with the desktop's chooser, lets a page draw the window's bar in place of the platform's title bar and menu bar, hears the files and folders dropped on a window by path, hears what the system asks the program to open and tells it what the program opened lately, and tells its windows to a tool that shows them where one is named.
keywords: WebView2, Edge WebView2 runtime, Win32 window, webwindow, webwindow.show, webwindow.Window, webwindow.Menu, webwindow.Item, webwindow.run, webwindow.later, webwindow.quit, webwindow.choose_directory, page_bar, title bar, custom title bar, frameless window, window controls, webwindow-say, bar-key, app-region, webwindow.asked_to_open, webwindow.lately, dropped, drag and drop, dropped files, dropped folder, file drop, open with, open event, Dock icon, Dock menu, recent documents, recent items, jump list, menu bar, menus, menu item, menu key, keyboard shortcut, mnemonic, several windows, second window, window position, window size, zoom, folder chooser, directory chooser, web view, webview, WKWebView, WebKitGTK, native window, desktop window, window of a page, window shown by a tool, window in a frame, postMessage webwindow
---
# Windows that show pages

`webwindow` shows a URL in a window of the desktop the program runs on. The window holds the
platform's own web view, so a program that uses it carries no browser of its own. It is what a
desktop app's window is ([Hosts](../apps/hosts.md#desktop-apps)), and what `neojac code --window`
opens ([neojac code](../toolchain/code.md)).

A program with one window and nothing to say to it calls `show`:

```jac
import sys;
import webwindow;

with entry {
    try {
        webwindow.show("http://127.0.0.1:8000/", "Notes", 1100, 720, 640, 480);
    } except OSError as e {
        print(f"no window: {e}", file=sys.stderr);
        sys.exit(1);
    }
}
```

A program that declares menus, opens more than one window or talks to its pages makes each
window a `Window`, opens it, and runs the desktop's loop until the last one is closed:

```jac
import sys;
import webwindow;
import from webwindow { Item, Menu, Window }

def heard(window: Window, told: str) {
    if told == "new" {
        Window(url=window.url, title="Notes", name="more", chosen=heard).open();
    } else {
        window.tell(told);
    }
}

with entry {
    file = Menu(
        title="&File",
        items=[
            Item(title="&New Window", told="new", key="Mod+Shift+N"),
            Item(title="&Save", told="save", key="Mod+S"),
            Item(),
            Item(role="close"),
            Item(role="quit"),
        ],
    );
    notes = Window(
        url="http://127.0.0.1:8000/",
        title="Notes",
        name="notes",
        menus=[file] + webwindow.standard_menus(),
        chosen=heard,
    );
    try {
        notes.open();
    } except OSError as e {
        print(f"no window: {e}", file=sys.stderr);
        sys.exit(1);
    }
    webwindow.run();
}
```

## The module

| Name | Meaning |
|---|---|
| `webwindow.show(url: str, title: str, width: int, height: int, min_width: int, min_height: int, icon: str = "", titled_by_page: bool = False, identifier: str = "")` | Opens one window, named `main`, with the standard menus, and returns once it is closed: `Window(...).open()` and then `run()` |
| `webwindow.Window(url: str, title: str, width: int = 1100, height: int = 720, min_width: int = 480, min_height: int = 320, icon: str = "", titled_by_page: bool = False, page_bar: bool = False, name: str = "", menus: list[Menu] \| None = None, chosen: Callable[[Window, str], None] \| None = None, closing: Callable[[Window], bool] \| None = None, dropped: Callable[[Window, list[str]], None] \| None = None)` | A window that shows the page at `url`: its content is `width` by `height` points and no smaller than `min_width` by `min_height`. Nothing is shown until `open` |
| `webwindow.run()` | Runs the desktop's loop, and returns once the last open window is closed, at once where none is open. Raises `OSError` where a window that was opened could then not show its page |
| `webwindow.later(does: Callable[[], None])` | Asks the thread that runs the windows to call `does`, soon. It is what every other thread says to a window with |
| `webwindow.quit()` | Closes every window, asking none of them, so that `run` returns |
| `webwindow.choose_directory(prompt: str, over: Window \| None = None, start: str = "") -> str \| None` | Asks for a directory with the desktop's own chooser, under the line `prompt`, and gives its path, or `None` when the chooser is dismissed. A directory may be made in the chooser. With `over` the chooser belongs to that window. With `start` the chooser opens in that directory, or in the nearest directory above it that exists: what a field already holds, a `~` in it read as the home directory. Raises `OSError` as `open` does |
| `webwindow.asked_to_open(heard: Callable[[list[str]], None] \| None = None) -> list[str]` | Gives the paths the system started the program to open, and has `heard` called with those it is asked to open while it runs ([What a program is asked to open](#what-a-program-is-asked-to-open)) |
| `webwindow.lately(opened: list[str])` | Tells the system the paths the program opened lately, the newest first, for it to offer them again ([What a program opened lately](#what-a-program-opened-lately)) |
| `webwindow.standard_menus() -> list[Menu]` | The menus a window has when it is given none: Edit, View and Window |
| `webwindow.Menu(title: str, items: list[Item] = [], role: str = "")` | One menu of a window's menu bar |
| `webwindow.Item(title: str = "", told: str = "", key: str = "", role: str = "", items: list[Item] = [], off: bool = False, checked: bool = False)` | One item of a menu. An `Item()` with nothing is a line between the items around it |

A `Window`'s methods:

| Method | Meaning |
|---|---|
| `open()` | Shows the window, or brings it to the front when it is shown already. Raises `OSError`, saying why, where no window can be shown, and `ValueError` where its menus cannot be |
| `close()` | Closes the window without asking it |
| `front()` | Brings the window before the others and gives it the keyboard |
| `retitle(title: str)` | Gives the window another title |
| `tell(what: str, value: any = None)` | Tells the window's page: a `webwindow` event on the page's `window`, whose `detail` is `{what, value}`. `value` is anything `json.dumps` writes |
| `set_menus(menus: list[Menu])` | Gives the window other menus, in place of the ones it has. Raises `ValueError` where they cannot be |
| `act(role: str)` | Does what an item with that role does |
| `choose(item: Item)` | Does what choosing `item` from a menu does |
| `drop(paths: list[str])` | Does what dropping those files and folders on the window does |

- `icon` is the path of an image file, a PNG for one, that stands for the program while its
  window is open: in the Dock on macOS, as the window's icon on Linux, and as the window's icon and
  its button in the taskbar on Windows. A file that cannot be
  read as an image is left out. An app bundle's own icon stands without it, as does the icon a
  Windows program is linked with ([`--icon`](../toolchain/build.md), or a desktop app's `icon`).
- `identifier` is what the desktop knows the program by, where it is given: the program's name to
  GTK, which a menu entry's `StartupWMClass` names, and on Windows the AppUserModelID, by which
  the taskbar puts the window with the shortcut that carries it. On macOS it is the bundle's own,
  from its `Info.plist`. A desktop app's window is given its app's
  ([Installing a desktop app](../apps/installing.md#what-names-the-app)).
- With `titled_by_page` the window takes the page's title (`<title>`, `document.title`) each time
  the page sets one, and keeps `title` until it does.
- With `page_bar` the window has no title bar and no menu bar of the platform's, and its page
  draws them ([A bar the page draws](#a-bar-the-page-draws)).
- The page is whatever the URL gives. A page the program itself serves is on a loopback
  address, which the web view takes as a secure context, as a browser does.
- The window is not a browser: it has no address bar, no tabs and no way back. A page that needs
  those gives them itself.

A page hears what it is told as any other event:

```js
window.addEventListener("webwindow", (e) => {
  if (e.detail.what === "save") save(e.detail.value);
});
```

## The loop, and the program's other threads

`run` is called on the program's main thread, and that thread runs the windows until the last of
them is closed. `open` and every method of a `Window` are called on it too: before `run`, or from
what the loop calls (`chosen`, `closing`, `dropped`, what `asked_to_open` was given, and what
`later` was given).

The program's other threads run meanwhile: one of them serves the pages the windows show, where
the program serves them itself. A desktop app serves its page from another process: its window is
the process that was started, and its server a child of it, started before the window
([Hosts](../apps/hosts.md#desktop-apps)). A thread that has something for a window gives `later`
a function, and the loop's thread calls it:

```jac
import threading;
import time;
import webwindow;
import from webwindow { Window }

def counts(window: Window) {
    def told {
        window.tell("tick", time.time());
    }
    for n in range(3) {
        time.sleep(1.0);
        webwindow.later(told);
    }
    webwindow.later(webwindow.quit);
}

with entry {
    window = Window(url="http://127.0.0.1:8000/", title="Count");
    window.open();
    def works {
        counts(window);
    }
    threading.Thread(target=works, daemon=True).start();
    webwindow.run();
}
```

What `chosen`, `closing`, `dropped`, what `asked_to_open` was given or a function given to `later`
raises is said on the program's standard error, as `webwindow: what was asked for later raised ValueError: ...`, and the loop goes on.

## Menus

A window has the menus its `menus` lists, in their order, and `standard_menus()` when it lists
none. An `Item` is one of four things:

| An item with | Is |
|---|---|
| `told` | A choice of the program's own. Choosing it calls the window's `chosen` with the window and `told`; in a window with no `chosen`, the page is told instead, as `tell(told)` tells it |
| `role` | One of the things a window does itself, below. It has the platform's own title and key unless it is given others |
| `items` | A menu inside the menu |
| Nothing | A line between the items around it |

- **A title's `&` stands before the character that opens the item from the keyboard,** on Linux
  and Windows: `"&File"` opens with Alt+F, and `"&Save"` is chosen with S while its menu is open.
  macOS has no such characters and shows the title without the mark. An `&` itself is `&&`.
- **A `key` chooses the item from anywhere in the window:** one character or `F1` to `F12`,
  after any of `Mod`, `Shift`, `Alt` and `Ctrl`, joined by `+`, as in `Mod+Shift+N`. `Mod` is ⌘ on
  macOS and Ctrl elsewhere. A key no item has goes to the page.
- **`off` greys an item out, and `checked` puts a mark beside it.** The program changes either
  by giving the window its menus again (`set_menus`).
- **A menu's `role` is `window` or `help`,** where it is the one a platform treats as such: macOS
  lists the program's windows in its Window menu, and puts a search field in its Help menu.

The roles:

| Role | Does | Key |
|---|---|---|
| `undo`, `redo`, `cut`, `copy`, `paste`, `select-all` | Edits the page's field that has the keyboard | Mod+Z, Mod+Shift+Z, Mod+X, Mod+C, Mod+V, Mod+A |
| `reload` | Loads the page again | Mod+R |
| `zoom-reset`, `zoom-in`, `zoom-out` | Sets the page's zoom, between a half and three times | Mod+0, Mod++, Mod+- |
| `full-screen` | Fills the screen with the window, and puts it back | F11; ⌃⌘F on macOS |
| `minimize`, `maximize` | Puts the window away, and makes it as large as the screen or puts it back | ⌘M and none on macOS; none elsewhere |
| `close` | Closes the window, as its own close button does | Mod+W |
| `quit` | Closes every window of the program, each as `close` does | Mod+Q |

The standard menus are Edit (the six edits), View (reload, the zooms and full screen) and Window
(minimize, maximize and close). A program that gives its own puts `standard_menus()` among them
where it wants those as well, as the example above does.

A menu that cannot be is a `ValueError` that says what is wrong with it, raised by `open` and
`set_menus` before anything is shown: a key that is no key, a role that is none, an item with
both a role and something it tells, an item that is no line and has no title.

## A bar the page draws

With `page_bar` a window has no title bar and no menu bar of the platform's. Its page fills the
window to its top edge and draws the bar itself, in its own colours, as an editor does. In
everything else the window stays the desktop's own: it is resized by its edges, it snaps and
maximizes as other windows do, and its items' keys go on working.

| Platform | The window | What the page draws |
|---|---|---|
| Windows | No caption and no menu bar. Its frame, its shadow and its edges stay | The menus, and the buttons that minimize, maximize and close |
| Linux | No header and no menu bar | The menus, and the buttons that minimize, maximize and close |
| macOS | A title bar with nothing drawn in it, over the top of the page, with the close, minimize and zoom buttons where they are. The menus stay in the menu bar at the top of the screen | Nothing of the window's: it leaves the buttons their room |

The window tells its page what to draw as `tell` tells it anything: a `webwindow` event whose
`what` is `bar`, sent when the page says it is ready and again whenever any of it changes. Its
`value`:

| Member | Meaning |
|---|---|
| `key` | What the page gives back with everything it says to the window |
| `menus` | The window's menus, each `{"title", "opens", "role", "items"}` with its items as [a tool is told them](#shown-by-a-tool); `opens` is the character Alt opens the menu with. Empty where the platform shows the menus itself |
| `laid` | The number of this layout of the menus |
| `controls` | Whether the page draws the buttons that minimize, maximize and close |
| `left` | The points the platform's own buttons take at the bar's left |
| `tall` | How tall the platform's bar is, in points, and 0 where the page chooses |
| `large`, `full` | Whether the window is maximized, and whether it is in full screen |

A page says something to its window by an event of its own, `webwindow-say`, on its `window`:

```js
const say = (said) => window.dispatchEvent(new CustomEvent("webwindow-say", { detail: said }));
let bar = null;
window.addEventListener("webwindow", (e) => {
  if (e.detail.what === "bar") bar = e.detail.value;
});
say({ does: "ready" });
document.querySelector("#close").onclick = () => say({ key: bar.key, does: "act", role: "close" });
```

| `detail` | Does |
|---|---|
| `{does: "ready"}` | Asks for the `bar` event. A page says it once it listens |
| `{key, does: "chosen", laid, at}` | Chooses an item from a menu: `at` is its place, the number of its menu and then of the item, and of each item below it, in the layout `laid` numbers. An item of a layout the window no longer has, one that is off and a gap are chosen by no one |
| `{key, does: "act", role}` | Acts on a role, as `act` does: `minimize`, `maximize` and `close` for the buttons |
| `{key, does: "drag"}` | Begins moving the window with the pointer. A page says it when the first button is pressed on its bar, and not on a menu or a button in it |

- **A page neojac compiled says it by the event.** Any other page gives the web view the same
  object as JSON text: `window.chrome.webview.postMessage(text)` on Windows, and
  `window.webkit.messageHandlers.webwindow.postMessage(text)` on macOS and Linux.
- **What is said with another `key` is not heard,** nor anything from a window with no
  `page_bar`.
- **On Windows an element styled `app-region: drag` moves the window too;** `app-region:
  no-drag` marks what lies in it and is no part of the bar. Elsewhere the page says `drag`. A
  double click on the bar is the page's to hear, and it asks for `maximize`.
- **The keys that go to a menu bar are told to the page,** on Linux and Windows: a `webwindow`
  event whose `what` is `bar-key` and whose `value` is the character of the menu Alt was pressed
  with, or nothing for F10, and on Windows for Alt alone. The page opens that menu, or its first.
- **`large` and `full` say when the window fills the screen,** where a page draws its maximize
  button as the one that puts the window back. In full screen the bar is the page's to keep or
  to put away.

What differs from a window with the platform's bar:

- **Windows offers its snap layouts from a window's own maximize button** when the pointer rests
  on it. A page's button maximizes and restores, and the layouts stay at Win+Z and at the
  screen's edges.
- **A page that does not load draws no bar.** The window is closed by the platform's own way
  (Alt+F4, the taskbar, the Dock), and its edges resize it.
- **On Linux under X11 with no compositor a window with no header has no edges to resize it
  by.** It is resized from the keyboard, as the window manager offers.

## Closing

A window that its user closes (its close button, the `close` role, the `quit` role, the
platform's own way of closing a window) first asks its `closing`, where it has one: the window
closes when that returns `True` and stays when it returns `False`. A program that has unsaved
work answers `False`, asks its user, and calls `close()` itself when they have answered.
`close()` and `webwindow.quit()` ask nothing.

```jac
import webwindow;
import from webwindow { Window }

glob unsaved: bool = True;

def may_close(window: Window) -> bool {
    if unsaved {
        window.tell("ask-to-save");
        return False;
    }
    return True;
}

with entry {
    Window(url="http://127.0.0.1:8000/", title="Notes", closing=may_close).open();
    webwindow.run();
}
```

## What is dropped on a window

A window with a `dropped` hears the files and folders its user drops on it from the desktop (a
file manager, the Finder, Explorer), by their paths: `dropped(window, paths)`, called at the
loop's next turn after the drop. Its page is given nothing of that drop. A window with no
`dropped` leaves what is dropped on it to its page, as a browser does: a page is given a file's
content and never its path.

```jac
import os;
import webwindow;
import from webwindow { Window }

def dropped(window: Window, paths: list[str]) {
    folders = [path for path in paths if os.path.isdir(path)];
    window.tell("folders", folders);
}

with entry {
    Window(url="http://127.0.0.1:8000/", title="Notes", dropped=dropped).open();
    webwindow.run();
}
```

`dropped` is given when the window is made. What else is dragged over a window that hears drops:

| Platform | A drag that carries no file |
|---|---|
| macOS, Linux | Goes to the page, as in a window that hears no drops: text, a link, what is dragged within the page |
| Windows | Is taken by nothing when it comes from outside the window: the page is given no drop from outside. What is dragged within the page stays the page's |

The paths are of files on the machine. What a file manager shows of another place (a share it has
not mounted, a phone) and gives no path for is left out, and a drop of nothing else is not heard.

## What a program is asked to open

A desktop gives a program something to open in one of two ways.

- **Linux and Windows start the program with the paths as its arguments,** each time: a file
  opened with it, a folder dropped on its icon, an entry of its jump list or an action of its
  desktop entry. The program reads `sys.argv`, and a program of which one runs at a time hands
  them to the one that runs.
- **macOS sends the running app an event,** and never arguments: a file or a folder opened with
  the app in the Finder, dropped on its icon in the Dock, chosen from its recent items, or named
  to `open -a`. What the app is started to open comes the same way, while it finishes starting.

`asked_to_open(heard)` is for the second, and safe to call for both. Called on the main thread
before the program opens its first window, it gives the paths the system started the program to
open, so that the program knows what to show first. From then on `heard(paths)` is called, on the
loop's thread, each time the program is asked to open something while it runs.

```jac
import sys;
import webwindow;
import from webwindow { Window }

def shows(path: str) {
    Window(url=f"http://127.0.0.1:8000/?at={path}", title=path).open();
}

def asked(paths: list[str]) {
    for path in paths {
        shows(path);
    }
}

with entry {
    for path in sys.argv[1:] + webwindow.asked_to_open(asked) {
        shows(path);
    }
    webwindow.run();
}
```

| Platform | What `asked_to_open` gives | When `heard` is called |
|---|---|---|
| macOS | What the app was started to open: nothing when it was started with nothing, from a terminal, or outside a signed-in desktop | Each time the app is asked to open something while it runs |
| Linux, Windows | Nothing: what the program is to open is in `sys.argv` | Never |

On macOS the Finder offers an app for a file or a folder, and the Dock lets one be dropped on its
icon, when the app's bundle says in its `Info.plist` that it opens that kind
(`CFBundleDocumentTypes`). `open -a` asks any app.

## What a program opened lately

`lately(opened)` tells the system what the program opened lately, the newest first, in place of
what it said before: the system offers those again, by the program's icon. `lately([])` says it
opened nothing. It is called on the loop's thread, like every method of a `Window`.

| Platform | Where they are offered | What choosing one does |
|---|---|---|
| macOS | The menu of the app's icon in the Dock, and Recent Items in the Apple menu | Asks the app to open it, starting the app where it is not running: `asked_to_open` gives it, or what it was given hears it |
| Windows | Under Recent in the program's jump list: the menu of its button in the taskbar, and of its entry in Start. Each is named by the last part of its path | Starts the program with the path as its one argument |
| Linux | Nowhere: a running program has no such list. The actions of a program's desktop entry are that, and they are written by what installs the entry | |

On Windows an entry that the user took out of the jump list is not put back, and where the user
has turned off recently opened items Windows shows none.

## Where a window was

A window with a `name` opens where it was and as large as it was when a window of that name was
last closed by the same program, maximized if it was, with the zoom its page had. `width` and
`height` are for the first time. A window with no name opens at `width` by `height` every time.
`show` names its window `main`.

| Platform | Where it is kept |
|---|---|
| macOS | In the program's own defaults, by the name of the program or the bundle it is in. The zoom is one for all the program's windows |
| Linux | `windows.json` in a directory named for the program under `$XDG_STATE_HOME`, `~/.local/state` where that is not set. A Wayland compositor places windows itself, so there the size and the zoom are kept and the position is not |
| Windows | `windows.json` in a directory named for the program in the user's local application data: `%LOCALAPPDATA%\<program>\windows.json` |

## Shown by a tool

A program run where `JAC_DEV_FRAMED` is set opens no window on the desktop. The variable names a
tool that shows the program's windows itself, as
[`neojac code`](../toolchain/code.md#a-programs-windows) does in its App card: `<port>:<token>`,
a listener at `127.0.0.1` and the token the program sends it first, on a line of its own. The
program is the one that runs on a desktop. `open`, `run`, `later`, a window's menus, what it
hears, what its page says to it and `choose_directory` do what they do there, each carried by a
line of JSON.

| The program says | When |
|---|---|
| `{"window": <id>, "does": "shown", ...}` | A window opens, and again when what it says of the window changes. It says the window's `url`, `title`, `width`, `height`, `min_width`, `min_height`, `titled_by_page`, `page_bar` and `name`, its `menus` and the number of their layout (`laid`), its `zoom`, and whether it is in full screen (`full`), maximized (`large`) or minimized (`away`) |
| `{"window": <id>, "does": "gone"}` | The window closed |
| `{"window": <id>, "does": "front"}` | The window is brought to the front |
| `{"window": <id>, "does": "tell", "what": ..., "value": ...}` | `tell`: the tool gives it to the window's page |
| `{"window": <id>, "does": "act", "role": ...}` | A role that is the page's to act on: `undo`, `redo`, `cut`, `copy`, `paste`, `select-all`, `reload` |
| `{"asks": <n>, "does": "directory", "prompt": ..., "start": ..., "window": <id>}` | `choose_directory`, which waits for the answer. `start` is the directory it is to open in, empty for none. `window` is 0 where it is over none |

| The tool says | And the program |
|---|---|
| `{"window": <id>, "heard": "chosen", "laid": <n>, "at": [<menu>, <item>, ...]}` | Does what the item does when it is chosen from its menu. `at` is the item's place, a number for the menu and one for each menu below it, in the layout `laid` numbers. An item of a layout the window no longer has, one that is off and a gap are chosen by no one |
| `{"window": <id>, "heard": "act", "role": <role>}` | Acts on the role as `act` does: `close` asks the window, `quit` asks each |
| `{"window": <id>, "heard": "front"}` | Brings the window to the front, out of being minimized |
| `{"window": <id>, "heard": "said", "said": <text>}` | Hears what the window's page said to it, as JSON text ([A bar the page draws](#a-bar-the-page-draws)) |
| `{"asks": <n>, "answer": <path>}` | Returns the path from `choose_directory`, and `None` for `null` |

A menu is said as `{"title", "role", "items"}` and an item as `{"gap", "title", "role", "key",
"off", "checked", "items"}`, with the titles as they are read (no `&`), a role's own title and
key where the item gives none, and the key as `{"name", "mod", "shift", "alt", "ctrl"}`. Menus
laid again as they were are the layout they were.

The tool shows each window's page in a frame, and a page neojac compiled talks to what frames
it, by `postMessage`, each message an object under the key `webwindow`:

| | Says | For |
|---|---|---|
| The page | `{"does": "ready"}`, to any origin | That it is a page that hears its window. The tool answers with `hello`, and the page then talks to that origin alone |
| The tool | `{"does": "hello", "keys": [{"at", "key"}, ...], "laid": <n>, "driven": <bool>}` | The keys of the window's items, each with the item's place, again whenever the menus change |
| The tool | `{"does": "tell", "what": ..., "value": ...}` | The page's `webwindow` event, as in a window of the desktop |
| The tool | `{"does": "act", "role": ...}` | An edit the page makes where its keyboard is |
| The page | `{"does": "title", "title": ...}` | Its title, whenever it changes |
| The page | `{"does": "key", "at": [...], "laid": <n>}` | A key of an item, pressed in the page |
| The page | `{"does": "says", "said": <text>}` | What it says to its window (`webwindow-say`), as JSON text |
| The page | `{"does": "refused", "role": "paste"}` | That the browser gave it no clipboard to paste from |

What differs from a window of the desktop:

- **Nothing is dropped on the window:** `dropped` is never called.
- **A window with `page_bar` is told `bar` as on a desktop,** with the menus and the buttons
  for its page to draw, and the tool draws no bar of its own over it. `drag` moves nothing.
- **The system asks nothing and is told nothing:** `asked_to_open` gives no paths, and `lately`
  tells no one.
- **Where a window was is not kept.** A `name` is said to the tool, which places the window.
- **When the tool goes away** every window is gone, and `run` returns.
- **A tool that does not answer** is an `OSError` from `open`, as a desktop with no display is:
  `the tool that shows this program's windows does not answer`.

## Each platform's window

| Platform | The web view | Its menus | Where it cannot be shown |
|---|---|---|---|
| macOS | WKWebView in an AppKit window, both part of macOS | In the menu bar at the top of the screen, those of the window in front, after the app's own menu | `there is no desktop session to show a window in`: the program was started outside a signed-in desktop, over SSH or by a daemon |
| Linux | WebKitGTK 4.1 in a GTK 3 window, opened as the window opens | In a bar at the top of the window | `GTK 3 and WebKitGTK 4.1 are not installed`, or `there is no display to show a window on` |
| Windows | WebView2, the web view of Microsoft Edge, in a window of Windows' own. Its runtime is part of Windows 11 and installed on most Windows 10; the program finds it where it is installed and carries nothing of it | In a bar at the top of the window | `the WebView2 runtime is not installed`, or `there is no desktop to show a window on` |
| Every other | None | None | `neojac has no web view for this platform yet` |

On macOS the program becomes an app while a window is open, with an icon in the Dock:

- The app's own menu comes first in the menu bar, named for the program or for the app bundle it
  is in: About, Hide, Hide Others, Show All, and Quit (⌘Q). A `quit` item in a menu of the
  program's is left out there, since that menu has it.
- Quitting the app asks each window as closing it does, and closes those that agree. When the
  Mac is shutting down or its user signing out, the program ends at once and `run` does not
  return.
- A link that asks for a new window (`target="_blank"`, `window.open`) opens in the user's
  browser. The page in the window stays.
- `alert`, `confirm` and `prompt` are the Mac's own dialogs, and a file field opens its file
  chooser.

On Linux and Windows:

- Alt with a menu's character opens that menu, and F10 goes to the menu bar. On Windows Alt
  alone does too. A window whose page draws its bar tells the page of those keys
  ([A bar the page draws](#a-bar-the-page-draws)).
- The `quit` item's title is Quit on Linux and Exit on Windows, unless it is given one.
- In full screen the menu bar is put away with the window's frame, and the items' keys go on
  working.

On Windows:

- The window's size is in points: it is scaled by the display's setting, and again when the
  window is moved to a display with another.
- A link that asks for a new window (`target="_blank"`, `window.open`) opens in the user's
  browser, when its address is `http:` or `https:`. A page that closes itself (`window.close()`)
  closes the window.
- The web view keeps its data (cookies, storage, its cache) in `WebView2` under a directory named
  for the program in the user's local application data: `%LOCALAPPDATA%\<program>\WebView2`.
- Where the runtime starts and then fails, the reason is `the WebView2 runtime could not be
  started` or `the WebView2 runtime made no web view`, with Windows' code for the failure.
