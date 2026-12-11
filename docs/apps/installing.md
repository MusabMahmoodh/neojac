---
description: What neojac build makes of a desktop app for its platform to install - a Debian package on Linux, a setup program on Windows, a disk image on macOS - the keys that name and describe the app, its icon at every size, an app that is also a command, a build given its program and its version, how each is signed, and what installing and removing it does.
keywords: installing an app, app setup program, app setup.exe, app bundle, Info.plist, icon, icns, ico, hicolor, apps.name, apps.identifier, apps.version, apps.publisher, apps.icon, apps.command, apps.category, apps.description, apps.homepage, apps.copyright, apps.entitlements, --with-program, --app-version, an app that is also a command, command line, PATH, signing an app, Authenticode, Jsign, AppUserModelID
---
# Installing a desktop app

`neojac build <app>` of a [desktop app](hosts.md#desktop-apps) writes what its platform installs,
and that alone, in `dist/`:

| Built for | `dist/` holds | A user installs it by |
|---|---|---|
| Linux | `<app>-<platform>.deb`, a Debian package | `sudo apt install ./desk-linux-x86_64.deb` |
| Windows | `<app>-<platform>-setup.exe`, a setup program | running it |
| macOS | `<app>-<platform>.dmg`, a disk image of `<name>.app` | opening it and dragging the app onto its link to Applications |

The app's program is built in `.jac/build/<app>/app-<platform>/`, with what it loads beside it.
`neojac run <app>` and `neojac dev` run it from there, and install nothing. An app with no window is
built as any other ([Artifacts](building.md#artifacts)).

`neojac build <app> --program` builds the program and no installable: `dist/` then holds the
program, as it holds an app's that has no window, and `-o` names where it is written. It is for
what starts the program itself: a script, a test, or a release that packs the program its own way.
`dist/` holds the one or the other, whichever the last build made.

```sh
neojac build desk                           # dist/desk-linux-x86_64.deb on Linux
neojac build desk --target windows-x86_64   # dist/desk-windows-x86_64-setup.exe, from any system
neojac build desk --program                 # dist/desk-linux-x86_64, the program
neojac run desk                             # the program itself, installed nowhere
```

## A build given its program and its version

A release that does something to the program before it is installed (signs it its own way, adds
to it, measures it) builds the program, does that, and has the installable made of the result:

```sh
neojac build desk --program -o out/desk            # the program
./seal out/desk                                    # what the release does to it
neojac build desk --with-program out/desk --app-version 1.4.2 -o out/desk.deb
```

`--with-program <file>` makes what the platform installs with that file as the app's program, in
place of the one the build would put there. The rest is the build's: what the program loads beside
it, the icon, the menu's entry, the launcher and the signatures. The build still answers for the
program. It takes the file when the program it would build stands, built from the project's
source as it is now with these options, whichever neojac built it; when it does not, it builds
that program first, as any build does, and then installs the file. On Windows a program given
already signed is left as it is signed, and one given unsigned is signed with the rest.

`--app-version <version>` is the version of what is installed, in place of `version` in
`jac.toml`, for a release whose version is decided as it is made. It is one to three numbers
joined by dots, as `version` is.

Both are of what a platform installs: a build with `--program`, a build of a file, and an app
that shows no window refuse them.

## What names the app

`[apps.<app>]` in `jac.toml` says what the installers show:

```toml
[apps.desk]
name = "Desk"
identifier = "dev.example.desk"
version = "1.4.0"
publisher = "Example Ltd"
icon = "art/desk.png"
category = "productivity"
description = """
A desk to keep notes at
Notes are kept in files of their own, in a folder the desk is given."""
homepage = "https://example.com/desk"
copyright = "LICENSE"
```

| Key | Without it | Is |
|---|---|---|
| `name` | The app's name in the archwire | What a desktop shows: the menu's entry, the bundle (`Desk.app`), and on Windows the folder and the shortcut it is installed as. It holds none of `<>:"/\|?*` and no control character, does not start or end with a space or a dot, and is no device's name on Windows (`CON`, `NUL`, `COM1`): [E2357](../reference/diagnostics/e22-4.md#e2357) |
| `identifier` | `app.jac.<app>`, each `_` a `-` | A reverse domain name: two or more names joined by dots, each a letter and then letters, digits and hyphens, 128 characters at most ([E1289](../reference/diagnostics/e12-4.md#e1289)). The bundle's identifier on macOS; the menu entry's file and the window's class on Linux; the window's and its shortcut's AppUserModelID, and the key of its entry in Settings, on Windows |
| `version` | `1.0.0` | One to three numbers joined by dots ([E2358](../reference/diagnostics/e22-4.md#e2358)) |
| `publisher` | The `name` | Who makes the app: the package's `Maintainer` on Linux, the publisher Settings lists on Windows. One line ([E2359](../reference/diagnostics/e22-4.md#e2359)) |
| `icon` | No icon: the platform's own | A PNG, by its path from the project's root ([below](#the-icon)) |
| `command` | The app is no command | The name its program is run by from a command line ([below](#an-app-that-is-also-a-command)): letters, digits, `-`, `_` and `.`, and another name than `name` ([E2367](../reference/diagnostics/e22-4.md#e2367)) |
| `category` | `Utility` in a Linux menu, the section `misc` of a Debian package, none in a bundle | What kind of app it is, as each desktop says it ([below](#the-category)): one of the names in the table there ([E2368](../reference/diagnostics/e22-4.md#e2368)) |
| `description` | The `name` | What the app is: a line, and any lines that follow it to say more. The line is the comment of the menu's entry on Linux and the package's synopsis; the lines after it are the package's description. Its first line is not empty, and it holds no control character but its line ends ([E2369](../reference/diagnostics/e22-4.md#e2369)) |
| `homepage` | None | The app's page on the web, an `http` or `https` address ([E2370](../reference/diagnostics/e22-4.md#e2370)): the package's `Homepage` on Linux |
| `copyright` | None | A file of text, by its path from the project's root, that says the app's copyright and license ([E2371](../reference/diagnostics/e22-4.md#e2371)): installed as `/usr/share/doc/<package>/copyright` on Linux |
| `entitlements` | Those the build finds the app needs | A list of entitlement keys the bundle is signed with on macOS, beside those the build finds it needs ([below](#on-macos-a-disk-image)): each of letters, digits, dots and hyphens ([E2372](../reference/diagnostics/e22-4.md#e2372)) |

## The category

`category` is one name, which each desktop is told in its own words: macOS as the bundle's
`LSApplicationCategoryType`, `public.app-category.<category>`; a Linux desktop as the menu
entry's `Categories`; Debian as the package's `Section`. Windows has no category for a program.

| `category` | In a Linux menu | Debian's section |
|---|---|---|
| `business` | `Office` | `misc` |
| `developer-tools` | `Development` | `devel` |
| `education` | `Education` | `education` |
| `entertainment` | `AudioVideo` | `misc` |
| `finance` | `Office;Finance` | `misc` |
| `games` | `Game` | `games` |
| `graphics-design` | `Graphics` | `graphics` |
| `healthcare-fitness` | `Utility` | `misc` |
| `lifestyle` | `Utility` | `misc` |
| `medical` | `Science;MedicalSoftware` | `science` |
| `music` | `AudioVideo;Audio;Music` | `sound` |
| `news` | `Network;News` | `news` |
| `photography` | `Graphics;Photography` | `graphics` |
| `productivity` | `Office` | `misc` |
| `reference` | `Education` | `misc` |
| `social-networking` | `Network` | `net` |
| `sports` | `Utility` | `misc` |
| `travel` | `Utility` | `misc` |
| `utilities` | `Utility` | `utils` |
| `video` | `AudioVideo;Video` | `video` |
| `weather` | `Utility` | `misc` |

## The icon

`icon` names one square PNG of at least 512 pixels a side, from which neojac makes every size a
desktop shows. It reads any PNG: grayscale, truecolor or palette, with an alpha channel, a `tRNS`
transparency or neither, at 1 to 16 bits a channel, interlaced or not, and checks every chunk's
CRC. A file that is no PNG it can read is [E2360](../reference/diagnostics/e22-4.md#e2360), which
says what is wrong with it; one that is not square, or is less than 512 pixels a side, is
[E2361](../reference/diagnostics/e22-4.md#e2361).

Each size is scaled down, never up, by averaging the source pixels each of its pixels covers, by
the area it covers of them. The average is taken in linear light, on premultiplied alpha: a pixel's
color is decoded from sRGB before it is averaged and encoded after, so a fine pattern keeps its
brightness, and a transparent pixel adds nothing of its color. Each size is written as an 8-bit
RGBA PNG, the same bytes for the same icon.

| Platform | Sizes | Where |
|---|---|---|
| Linux | 16, 24, 32, 48, 64, 128, 256 and 512 | `/usr/share/icons/hicolor/<n>x<n>/apps/<identifier>.png` |
| Windows | 16, 24, 32, 48, 64 and 256 | The program's icon, a resource linked into it, which Explorer, the Start menu, the taskbar, the window and Settings show; and the setup program's |
| macOS | 16 to 512, and 1024 from an icon of 1024 or more | `Contents/Resources/AppIcon.icns` |

The icon is read as the program is built, so a changed icon builds it again.

## An app that is also a command

A program that shows a window when it is opened from the desktop, and is run from a command line
too, says the command's name:

```toml
[apps.desk]
name = "Desk"
command = "desk"
```

The app and the command are one program, installed under both names. It is started by the one or
the other, and tells which by `sys.argv[0]`: the app's `name` when it was opened as the app, from
the menu, the Dock or its shortcut, and the command's when it was run as the command.

<!-- example: not checked: it is one module of an app's program -->
```jac
import os;
import sys;
import from stdjac { show }

with entry {
    if os.path.splitext(os.path.basename(sys.argv[0]))[0] == "Desk" {
        show();
    } else {
        print("desk given", sys.argv[1:len(sys.argv)]);
    }
}
```

| Platform | The app | The command |
|---|---|---|
| Linux | `/usr/lib/<package>/<name>`, which the menu's entry starts | `/usr/bin/<command>`, a link to it |
| Windows | `<name>.exe`, which the shortcut opens | `bin\<command>.exe`, with `bin` on the user's `Path` |
| macOS | `<name>.app/Contents/MacOS/<name>` | That file: the image puts nothing on a `PATH` |

On Windows a program is a console program or a windowed one, and never both: Windows opens a
console for the first wherever it is started, and gives the second none to write to. So the
command is the app's program, a console program, and `<name>.exe` is a windowed program of
neojac's, with the app's icon, that starts it with no console: by its own path as `sys.argv[0]`,
with the arguments it was given, and without waiting for it. Its source is the runtime's
`setup/launch.windows.jac`, beside the setup program's.

## On Linux, a Debian package

The build writes the package itself, with no tool of Debian's, so it is made on any system: an
`ar` archive of `debian-binary`, `control.tar.xz` and `data.tar.xz`. It installs:

| Path | Is |
|---|---|
| `/usr/lib/<package>/` | The app's program, and what it loads beside it |
| `/usr/bin/<command>` | Where the app is [also a command](#an-app-that-is-also-a-command), a link to its program |
| `/usr/share/applications/<identifier>.desktop` | The menu's entry: it starts the program, says the description's first line as its comment and the [category](#the-category), and names the icon and the window's class (`StartupWMClass`) by the identifier |
| `/usr/share/icons/hicolor/` | The icon at each size |
| `/usr/share/doc/<package>/copyright` | The file `copyright` names, where the app says one |

`<package>` is the app's name in the archwire, in lower case, with each `_` a `-`. The package's
`control` gives its version, its architecture (`amd64` or `arm64`), its maintainer (the publisher),
its installed size, its section (the [category](#the-category)'s), its homepage where the app says
one, its description (a line of which that says nothing is written as Debian writes one, ` .`), and
what it depends on: the C library neojac builds for, GTK 3 and WebKitGTK 4.1, which its window
opens. The program gives GTK the identifier
as its name, so the desktop knows its window for the menu's entry. `sudo apt remove <package>`
removes it.

## On Windows, a setup program

`<app>-<platform>-setup.exe` is neojac's setup program, built windowed for the platform with the
app's icon (`neojac build --icon`), so Explorer shows the setup file as the app, with a zip
at its end that holds `setup.json` and the app's program and what it loads, under `app/`. The zip's
offsets count from the start of the file, so the whole file is a zip as it stands. `setup.json`
says the name, the identifier, the version, the publisher, the program the shortcut opens, the
command that program starts where the app is [also a command](#an-app-that-is-also-a-command), the
directories put on the user's `Path` and whether the app needs WebView2, and under `uninstaller`
what the setup program's
header said before its zip was added: its checksum and where its own signature is (`signature_at`
and `signature_size`, both 0 where it is unsigned).

Run, it installs the app for the user who runs it, and asks for no administrator:

- the app in `%LOCALAPPDATA%\Programs\<name>\`, with `uninstall.exe` beside it: the setup
  program alone, without its zip, with the header `setup.json` keeps written back, so that it is
  byte for byte the program as it was built and signed;
- a shortcut in the user's Start menu, `<name>.lnk`, with the identifier as its AppUserModelID;
- an entry in Settings > Apps (`HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\<identifier>`),
  with the name, the version, the publisher, the size and the program's icon;
- the WebView2 runtime, where Windows does not have it: its installer is fetched from Microsoft by
  Windows' own download (`URLDownloadToFileW`), and run only once `WinVerifyTrust` has found its
  signature good and Microsoft's.

It shows its progress, and starts the app when it is done. `--quiet` shows nothing, starts
nothing, and says on its error stream why it failed, if it does. Setup ends with status 0 when it
installed the app, 1 when it did not, and 2 when its command line is not `--quiet` or nothing; the
uninstaller with 0 when it removed the app, 1 when it removed nothing, and 3 when it removed
everything but its own file, because Windows PowerShell, which removes that file once the
uninstaller ends, could not be started. A setup that fails puts back what
was there before it. Installing a newer version over the app replaces it, once the app is closed.
Removing it in Settings, or running the entry's `uninstall.exe --quiet`, removes the folder, the
shortcut and the entry, with every item in a folder's menu in Explorer that starts a program in
that folder: one an app added for itself under `HKCU\Software\Classes\Directory\shell` or
`Directory\Background\shell`.

The app's program is windowed: Windows opens no console for it. Where the app is
[also a command](#an-app-that-is-also-a-command), its program is a console program in the folder's
`bin`, the program the shortcut opens is the windowed one that starts it, and setup puts `bin` on
the user's `Path`, which removing the app takes off again. The window takes the identifier as its
AppUserModelID, so the taskbar keeps it with its shortcut.

## On macOS, a disk image

The image holds `<name>.app` and a link to `/Applications`. In `<name>.app/Contents/`:

| Path | Is |
|---|---|
| `MacOS/<app>` | The app's program, and what it loads beside it. `MacOS/<name>` where the app is [also a command](#an-app-that-is-also-a-command) |
| `Info.plist` | The name, the identifier, the version, the program, the icon, the [category](#the-category) where the app says one, and the macOS neojac builds for, as the least the app runs on |
| `Resources/AppIcon.icns` | The icon |

The bundle is signed with the hardened runtime and the entitlements the app needs under it:
`com.apple.security.cs.allow-jit` where it runs Node or npm packages, and
`com.apple.security.cs.disable-library-validation` where it loads libraries it built (CPython, npm
packages, a space in its process, a shared library), and with those `entitlements` lists, for what
the build cannot find the app needs: a program that makes code as it runs, a microphone, a camera.
`codesign` and `hdiutil` are macOS's own, so a
desktop app for macOS is built on a Mac: `neojac build desk --target macos-aarch64` elsewhere stops
with [E5090](../reference/diagnostics/e50.md#e5090) and writes nothing in `dist/`. An app whose
archwire runs a page in its window is refused before anything of it is built; one whose window is
its program's `show()` is known to be a desktop app only once its program's code is read, so its
pages and program are built first.

## Signing

What signs the app is what the build is given in its environment. Given none of a platform's
variables, it is unsigned (on macOS, signed ad hoc: it runs where it was built, and macOS asks
before it opens it anywhere else). Given some and not the rest, the build stops and names what is
missing.

| Platform | Variables | Given all of them |
|---|---|---|
| macOS | `NEOJAC_SIGN_P12`, `NEOJAC_SIGN_PASSWORD`, `NEOJAC_NOTARY_KEY`, `NEOJAC_NOTARY_KEY_ID`, `NEOJAC_NOTARY_ISSUER_ID` ([Environment](../reference/environment.md#signing-an-app)) | The bundle is signed with the Developer ID the certificate is, with a timestamp, notarized by Apple and stapled; then the image is signed, notarized and stapled too |
| Windows | `NEOJAC_SIGN_AZURE_TENANT_ID`, `NEOJAC_SIGN_AZURE_CLIENT_ID`, `NEOJAC_SIGN_AZURE_CLIENT_SECRET`, `NEOJAC_SIGN_AZURE_ENDPOINT`, `NEOJAC_SIGN_AZURE_ACCOUNT`, `NEOJAC_SIGN_AZURE_PROFILE` | Azure Artifact Signing signs the setup program and the app's program before they go into the setup file, and then the setup file, whole: Authenticode's digest covers what follows the program's image, so the zip is added first and the signature last. The setup program's own signature stays in the file, as data the outer signature covers, and the uninstaller setup writes is the setup program as it was signed |

A Debian package is not signed: the repository it is published in signs its index. Windows' signer
is [Jsign](https://github.com/ebourg/jsign), on a Java of its own, both pinned by neojac and fetched
into its store the first time an app is signed.
