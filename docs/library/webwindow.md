---
description: The webwindow module, which shows a URL in a window of the platform's own web view - WKWebView on macOS, WebKitGTK on Linux, WebView2 on Windows - until the window is closed, and asks for a directory with the desktop's chooser.
keywords: WebView2, Edge WebView2 runtime, Win32 window, webwindow, webwindow.show, webwindow.choose_directory, folder chooser, directory chooser, web view, webview, WKWebView, WebKitGTK, native window, desktop window, window of a page
---
# A window that shows a page

`webwindow` shows a URL in a window of the desktop the program runs on. The window holds the
platform's own web view, so a program that uses it carries no browser of its own. It is what a
desktop app's window is ([Hosts](../apps/hosts.md#desktop-apps)), and what `neojac code --window`
opens ([neojac code](../toolchain/code.md)).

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

## The module

| Name | Meaning |
|---|---|
| `webwindow.show(url: str, title: str, width: int, height: int, min_width: int, min_height: int, icon: str = "", titled_by_page: bool = False)` | Opens a window titled `title` whose content is `width` by `height` points and no smaller than `min_width` by `min_height`, shows the page at `url` in it, and returns once the window is closed. Raises `OSError`, saying why, where no window can be shown |
| `webwindow.choose_directory(prompt: str) -> str \| None` | Asks for a directory with the desktop's own chooser, under the line `prompt`, and gives its path, or `None` when the chooser is dismissed. A directory may be made in the chooser. Raises `OSError` as `show` does |

- `icon` is the path of an image file, a PNG for one, that stands for the program while its
  window is open: in the Dock on macOS, as the window's icon on Linux, and as the window's icon and
  its button in the taskbar on Windows. A file that cannot be
  read as an image is left out. An app bundle's own icon stands without it.
- With `titled_by_page` the window takes the page's title (`<title>`, `document.title`) each time
  the page sets one, and keeps `title` until it does.
- `show` runs the desktop's event loop until the window closes, so it is called on the program's
  main thread, and nothing else of that thread runs meanwhile. A program that serves the page
  it shows serves it from another process, as a desktop app does (its window is the process that
  was started, and its server a child of it, started before the window), or from another
  thread.
- The page is whatever the URL gives. A page the program itself serves is on a loopback
  address, which the web view takes as a secure context, as a browser does.
- The window is not a browser: it has no address bar, no tabs and no way back. A page that needs
  those gives them itself.

## Each platform's window

| Platform | The web view | Where it cannot be shown |
|---|---|---|
| macOS | WKWebView in an AppKit window, both part of macOS | `there is no desktop session to show a window in`: the program was started outside a signed-in desktop, over SSH or by a daemon |
| Linux | WebKitGTK 4.1 in a GTK 3 window, opened as the window opens | `GTK 3 and WebKitGTK 4.1 are not installed`, or `there is no display to show a window on` |
| Windows | WebView2, the web view of Microsoft Edge, in a window of Windows' own. Its runtime is part of Windows 11 and installed on most Windows 10; the program finds it where it is installed and carries nothing of it | `the WebView2 runtime is not installed`, or `there is no desktop to show a window on` |
| Every other | None | `neojac has no web view for this platform yet` |

On macOS the program becomes an app while the window is open, with an icon in the Dock and a menu
bar of its own:

| Menu | Holds |
|---|---|
| The app's own, named for the program, or for the app bundle it is in | About, Hide, Hide Others, Show All, and Quit (⌘Q) |
| Edit | Undo, Redo, Cut, Copy, Paste, Select All, with their usual keys, for the page's fields |
| View | Reload (⌘R); Actual Size (⌘0), Zoom In (⌘+) and Zoom Out (⌘−), which set the page's zoom between a half and three times; Enter Full Screen (⌃⌘F) |
| Window | Minimize (⌘M), Zoom, Close (⌘W) |

- Quitting the app closes the window, and `show` returns as it does when the window's own close
  button is used. When the Mac is shutting down or its user signing out, the program ends at once
  and `show` does not return.
- The window opens where it was and at the size it had when the same program last closed its
  window, with the zoom its page was last given.
- A link that asks for a new window (`target="_blank"`, `window.open`) opens in the user's
  browser. The page in the window stays.
- `alert`, `confirm` and `prompt` are the Mac's own dialogs, and a file field opens its file
  chooser.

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
