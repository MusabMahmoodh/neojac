---
description: neojac cloud, a project kept in neojac's cloud and worked on in a cloud instance - sending a repository, listing projects, cloning one back, what an account may have, the agent in an instance, sharing a version in the gallery, what a shared page may do, and remixing.
keywords: neojac cloud, cloud projects, cloud send, cloud clone, cloud instance, a project kept by the platform, workspace, code.neojac.dev, share, gallery, explore, listing, shared page, sandbox, remix
---
# cloud

`neojac cloud` keeps a project in neojac's cloud. A project there is a git repository the platform
keeps for an account, worked on in a browser in a **cloud instance**: [`neojac code`](code.md) on
a machine of the platform's, at `https://code.neojac.dev`, which sleeps when no one works in it
and wakes when its page is opened. It takes the session [`neojac login`](publish.md#signing-in)
keeps.

```sh
neojac cloud projects                  # the account's projects, and its hours this month
neojac cloud send                      # this repository, as a project
neojac cloud clone shop                # a project, back on this machine
```

- **A project is made** empty or as a remix of another at one of its commits (both at the console,
  `https://launch.neojac.dev/console`), or sent from a machine: `cloud send`, run in a git
  repository, sends every ref of it, as a project named as the repository's `jac.toml` names it
  (`--as` names it otherwise). A remix holds the other's files at that commit as one commit of its
  own, which says what it was remixed from, and none of its history.
- **Its record is its repository,** every ref of it: its branches, the checkpoints its agents'
  turns made (`refs/neojac/turns/`), and what its instance held that was not committed, with its
  sessions of work. The platform takes what changed from the instance as it is worked in, a
  minute apart at most, and all of it before the instance sleeps. An instance's disk is a cache of
  the record: one forgotten is made again from it.
- **`cloud clone <name> [<directory>]`** brings the record back into a new directory (the
  project's name, by default), as a repository: its refs as they were recorded, its branch checked
  out, and the files as its instance last held them.
- **Opening a project** at the console wakes its instance, and opens its page,
  where one drives it as the person who runs `neojac code` does. The page asks the instance
  itself, at an address of the instance's own; nothing the instance runs answers at a name of
  the platform's. An instance sleeps after a quarter of an hour in which no page asked it anything
  and no agent's turn ran.
- **An app is published from a commit** of a project, at the console, as
  [`neojac publish`](publish.md) publishes one from a machine: the instance gives
  the platform that commit's files, and the app is built from them
  with the project's release of neojac. Such an app is the project's, and stays the account's when
  the project is deleted.
- **What an account may have** is the platform's operator's to set: an account whose address is
  checked has projects (10 at most) and one instance awake at a time, for 60 hours of each month,
  with a disk of 10 GiB; the console says what of the hours it has used. A project is worked on
  with a release of neojac whose `neojac code` is hosted, the first after 0.5.7 or later.

## The agent in an instance

An instance's sessions are worked with Claude, by its
[Agent Client Protocol](https://agentclientprotocol.com) adapter, which the platform runs in the
instance. Its Agents panel lists the agents the platform gives the instance and chooses which of
them a new session uses; the platform adds them, and the panel adds none and holds no key.

- **The platform's agent** is offered to every account whose address is checked, with an
  allowance each month of the model's use, which the platform's operator sets (about $5 to begin).
  The platform reaches the model for it: its key is never in an instance. What each answer used is
  counted, at the prices of the model it used, and the Agents panel and the console say what of
  the month's allowance is used and what is left. Once it is used, the agent's next request is
  refused, with what to do: give a key of your own at the console. The allowance begins again with
  the month.
- **A key of your own** is given at the console, once for the account, and every instance of the
  account then has a second agent, `claude-own`, that uses your account with the model's provider:
  what it uses is not counted against the allowance, and is your provider's to bill. The key is
  kept by the platform, given to your instances' agent alone, and never sent to a page: not the
  instance's page, not the console's. The console forgets it when asked to.
- **A platform whose operator gives it no key of its own for the model** offers no agent of its
  own: its instances have the agent of an account's own key alone, and the Agents panel says so.

## Sharing, and the gallery

A project is shared from its card at the console: a **version** of it, made of one of its
commits, which then never changes, shown at a listing of the platform's gallery,
`https://neojac.dev/explore`, which anyone may open with no account. Nothing is sold; anything
listed may be played, looked inside and, unless its owner says no, remixed.

- **What a version keeps:** the commit's source, so that a remix of it does not need the project;
  what its page shows of the project at that commit, which **Look inside** opens read-only,
  as a recording ([code](code.md#a-recording-a-project-with-no-server)); and what there is to play
  or use.
- **What there is to play is one of the project's apps,** which the owner names. An app that runs
  no space and only serves pages (a browser space, a wasm space's canvas: a game is one) is a
  **page**: it is built for the path its version is served at (`neojac build <app> --under
  /play/<listing>/<version>/`, [building](../apps/building.md#a-page-its-host-puts-anywhere)), and
  the files that build makes of it are kept with the version and served as they are. Any
  other app runs a program, and its listing points at that app as published from the project, which
  is published first. A project with both is shared as the one its owner names.
- **Sharing again** makes a new version at the same listing, which shows the newest; each
  version's files stay where they were.
- **Sharing asks the owner to agree to the platform's terms** of what may be shared, and is
  open once the platform names them; until then the gallery says it is not open yet.
- **A listing** has a title, a line about it and tags, which its owner changes at the console,
  and says how often it was opened and remixed, counted without keeping who. Its owner withdraws
  it; the platform's operator may hold it, saying why, which its page and its owner are told.
  Anyone may report one, saying what is wrong with it.

### What a shared page may do

A shared page is someone else's code in its visitor's browser, so each runs apart from the
platform and from every other:

- **It is served at a name of the apps' domain** (`play.neojac.app`), never at one of the
  platform's, under a path of its listing and version.
- **Every document it serves is sandboxed** (`Content-Security-Policy: sandbox allow-scripts
  allow-pointer-lock allow-orientation-lock`): the browser gives it an origin of its own, `null`,
  framed in the gallery or opened by itself. It runs its scripts, its WebAssembly, its canvas, and
  locks the pointer and the screen's orientation, as a game does. The gallery frames it with
  fullscreen allowed.
- **What that takes from it:** it keeps nothing in the browser (no `localStorage`, no cookies, no
  IndexedDB: each throws a `SecurityError`), reads nothing of the page that frames it or of any it
  frames, and is no same origin as any other page, its own versions among them. A page that must
  keep something keeps it in the app it is shared beside, or loses it when it is closed.
- **Its files are fetched from any origin** (`Access-Control-Allow-Origin: *`,
  `Cross-Origin-Resource-Policy: cross-origin`), typed as their kind, and kept for good: a version
  never changes.

## Remixing

**Remix**, at a listing's page, makes a project of the remixer's own from the version's source: one
commit, which says what it was remixed from, and none of the original's history. It is opened in
its instance as any project is, and may be shared in its turn. A project of one's own is
remixed at the console from any of its commits.

