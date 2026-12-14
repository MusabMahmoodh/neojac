---
description: How neojac replaces itself with a newer release - what neojac update fetches, checks and tries before it keeps a release, when a release takes over, which neojac follows the releases by itself and how often it asks, how to stay at a release or turn it off, and where it keeps what (neojac update, NEOJAC_UPDATE).
keywords: update, neojac update, upgrade, self-update, auto-update, app update, newest release, follows the releases, update off, update on, downgrade, NEOJAC_UPDATE, neojac.next
---
# update

neojac is one file, and `neojac update` puts a newer release of that file in its place. A neojac
that the installer put in place as the latest release also does it by itself: it fetches a newer
release alongside a build, and that release takes over as a later command starts.

```sh
neojac update             # take the newest release, if it is newer than this one
neojac update 0.5.3       # take that release, older or newer, and stay at it
neojac update on          # this neojac follows the releases
neojac update off         # it stays as it is until `neojac update` is run
```

## What an update does

1. **It fetches the release**: the download for this machine's platform,
   `neojac-<version>-<platform>.gz` (`neojac-<version>-<platform>.exe.gz` on Windows), from
   where this neojac's own release was published.
2. **It checks the download against its digest**, the `.sha256` published beside it. A download
   that does not match is not kept.
3. **It tries the release**: the fetched neojac builds a one-line program, and the program runs.
   A release that cannot do that on this machine is not kept.
4. **It keeps the release ready** beside neojac, as `.neojac.next` in the same directory
   (`.neojac.exe.next` on Windows).
5. **The release takes over**: one rename puts it in neojac's place, whole. There is no moment at
   which `neojac` is a file half written. On Windows, where a program that is running cannot be
   replaced or removed but can be renamed, `neojac.exe` is first moved aside in its directory,
   as `.neojac.exe.<pid>.was`, and the release is then moved to its name; if that fails, the
   move aside is undone. What was moved aside is removed as a later command starts, once no
   process runs it.

A step that fails ends the update and changes nothing: neojac is the file it was.

### An app

A neojac that is an app's program, `Neojac.app/Contents/MacOS/Neojac` on macOS
([Install](../start/install.md#the-app-on-macos)), is replaced as an app is: whole. It is so
whatever it is run as, the app or a command: what it is replaced as is where its file is.

| Step | For the one file | For an app |
|---|---|---|
| What is fetched and checked | `neojac-<version>-<platform>.gz` | `neojac-<version>-<platform>.dmg`, the disk image the app was installed from |
| What is tried | The file | The image is opened and its app copied out; the program inside the copy builds and runs the one-line program |
| Where it is kept ready | `.neojac.next`, beside neojac | `.Neojac.app.next`, beside the app |
| How it takes over | One rename | The app is moved aside, the new one moved into its place, and the old one removed. If the new one cannot be moved in, the old one is moved back |

So the app's program, what the app says its version is, its icon and its signature are always one
release's. The directory that must be yours to write to is the one the app is in, `/Applications`
for one.

On Windows the app is the folder `Neojac` its setup program installed
([Install](../start/install.md#the-app-on-windows)): its `bin\neojac.exe` is the one file,
replaced as above, and `Neojac.exe`, which only starts it, is not replaced. A neojac in a folder
a setup program installed (one that holds the setup's `uninstall.json`, and is where the entry in
Settings > Apps that the record names says the app is installed) also tells that entry, and the
record, the version it took and the folder's size, so that Settings shows the version that runs.

An app **follows the releases from its first start**, as a neojac the installer put in place
does, when no neojac on the machine follows them yet. `neojac update off`, run with the app's
program, stops it, and it is not turned on again by a later start. Its start is also one of the
moments it asks which release is the newest, at most once a day. A release that is ready takes
over when the app next starts with nothing of it running, so quitting the app and opening it
again is how a release that is ready is taken.

**A neojac a Debian package installed** ([Install](../start/install.md#the-app-on-linux)) is the
one file, in a directory that is root's. It follows no releases and asks for none, as any neojac
in [a directory that is not yours to write to](#where-nothing-is-replaced), and `neojac update` says
who can replace it. A newer release is a newer package, installed over it.

The digest is published with the release it describes. It tells a damaged or cut-off download from
a whole one. It does not tell a release from one that was altered where it is published.

## When a release takes over

A release takes over only when no other command of that neojac is running, so that a build, a test
run or `neojac dev` never finds itself a different neojac half way through.

- `neojac update` puts the release in place at once when it is the only command running, and says
  `neojac 0.6.0 took over from 0.5.3.`
- Otherwise it says the release is ready, and the release takes over when a command next starts
  with no other running. That command prints one line on standard error,
  `neojac 0.6.0 took over from 0.5.3`, and then runs as the new release, with the arguments it was
  given (on Windows, by running the new release and ending with its status).

A command counts as running from its start to its end. A program that `neojac run` started is not
neojac, and does not count. A command that stays up does: `neojac dev`, a viewer that is serving,
and the language server an editor keeps running (`neojac lsp`). While one of them runs, a release
that is ready waits; it takes over at the first command started after they have ended.

## Following the releases

One neojac on a machine follows the releases: the one `install.sh` put in place as the latest
release, or the one `neojac update on` was last run with. A neojac installed with `--version`, and
a copy placed any other way (in a container image, by a build script that pins it), follows
nothing and is never replaced unless `neojac update` is run with it.

The neojac that follows asks which release is the newest when a build, a test run, an install or
`neojac dev` starts, or when it starts as [an app](#an-app), at most once a day. It asks alongside the command, in a process of its own:
the command waits for nothing and is no slower when the network is. What it asks for is one small
file of the newest release, `neojac-version.txt`; nothing about the machine or its use is sent.

When the newest release is newer, that process goes on to fetch, check and try it, as `neojac
update` does, and leaves it ready. It takes over as described above, when a command starts with no
other running. What the process printed is in `~/.neojac/update/log`.

## Staying at a release

- `neojac update 0.5.3` takes that release, whether it is older or newer, and neojac stays at it:
  it stops following the releases, so that going back to a release is not undone the next day.
- `neojac update off` leaves neojac as it is, and discards a release that is ready and has not
  taken over.
- `neojac update` alone takes the newest release once, and changes nothing about whether neojac
  follows.
- `neojac update on` follows the releases again.

## Where nothing is replaced

| Where | What holds |
|---|---|
| `NEOJAC_UPDATE=off` (or `0`, `false`, `no`) | A run with it set asks for nothing, and a release that is ready does not take over as it starts. `neojac update` run by hand still fetches and takes over |
| CI (`CI`, `GITHUB_ACTIONS` and the others [telemetry](telemetry.md#turning-it-off) knows) | The same as `NEOJAC_UPDATE=off` |
| A neojac built from source | It has no release. `neojac update` says so, and it follows nothing |
| A directory that is not yours to write to | A neojac in one asks for nothing, and `neojac update` says who can replace it |

## Where it is kept

Under `~/.neojac/update/`, apart from the store, so that clearing the store changes nothing
about which neojac follows the releases:

| Path | What it is |
|---|---|
| `follows` | The path of the neojac that follows the releases. Absent when none does |
| `offered` | That an app has been made the one that follows, once, so that `neojac update off` is not undone by its next start |
| `asked` | When the newest release was last asked for |
| `ready` | Which neojac a release is ready for, and its version, from when it is tried until it takes over |
| `log` | What the last update that ran alongside a command printed |
| `fetching` | Held by an update while it runs, so that two never fetch at once |

The release that is ready is `.neojac.next` (`.neojac.exe.next` on Windows), beside the neojac it
is for, or `.Neojac.app.next` beside an app. `install.sh --uninstall`
removes all of it.
