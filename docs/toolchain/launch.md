---
description: neojac launch, an app sent to the hosting platform and looked after there - signing in, launching a project's app from its source, the release of neojac it is built with, the name it is launched as and its address, what is sent and what is not, its secrets, its logs, its domains, and where the session is kept.
keywords: neojac launch, publish, gallery, explore, listing, published page, sandbox, deploy, hosting, hosting platform, launch login, launch deploy, launch secrets, launch logs, launch domains, launch.json, launch projects, a project kept by the platform, workspace, code.neojac.dev, remix
---
# launch

`neojac launch` puts an app a project builds on the hosting platform, and looks after it there. The
platform builds the app from the project's source, runs as many instances of it as its callers
need and none while it has no callers, and keeps what the app keeps (its graph, its accounts, its
files) where every instance reaches it.

```sh
neojac launch login                          # sign in, once
neojac launch deploy web                     # launch the project's app `web`
neojac launch secrets set ANTHROPIC_API_KEY  # a variable of its environment
neojac launch logs                           # what its instances said last
neojac launch domains add shop.example       # another name it answers at
neojac launch delete                         # take the app away, with what it keeps
```

## Signing in

`neojac launch login` signs in to the platform, which is at `https://launch.neojac.dev`; an address
given after it names another platform. Signing in is done in a browser, at a page of the platform:

```text
To sign in to https://launch.neojac.dev, open

    https://launch.neojac.dev/__jac/auth/device?code=WRQB-NRZQ

sign in there, and check that the page shows the code WRQB-NRZQ
```

Open the link on this machine or on any other. The page asks for a username and a password, or makes
an account (`Create account`), shows the code, and asks whether the program is yours: `Sign it in`.
`login` waits for that, ten minutes at most, and nothing typed at the page comes to this machine but
the session. The session is kept for the commands that follow, on this machine and for this user:

| System | The session's file |
|---|---|
| Linux | `$XDG_CONFIG_HOME/neojac/launch.json`, else `~/.config/neojac/launch.json` |
| macOS | `~/Library/Application Support/neojac/launch.json` |
| Windows | `%APPDATA%\neojac\launch.json` |

`NEOJAC_CONFIG_DIR` names another directory for it ([Environment](../reference/environment.md)).
The file holds the address, the account's name and the session's token, and only its owner can
read it: on Windows its access control list grants it to the user, SYSTEM and Administrators
alone, and takes nothing from its directory's. Every other command of `launch` says `you are not signed in` until there is one.

### An account, and its console

An account is made at the page `login` opens, or beforehand at `https://neojac.dev/signup`, which
also says what to run next. Where the platform offers them, the same pages sign in through GitHub or
Google, and such an account has no password of its own.

**Where the platform mails its accounts, an account launches once its address is checked.** A link
is mailed to the address the account was made with; following it and choosing `Check my address`
is the check, and `deploy` says so until then. An account made through GitHub or Google is checked
by them. The same pages mail a link that sets a new password (`Forgot your password?`).

`https://launch.neojac.dev/console` is the account in a browser: its apps and how each one's latest
launch went, what each said, its secrets' names, its domains with the records to make, deleting one,
and the account's address with the link mailed again. It does what the commands here do, and
launches nothing: an app is launched from its source, by `neojac launch deploy`.

## Launching an app

`neojac launch deploy <app>`, run in a project, launches the app of that name, one the project's
`archwire.jac` declares and `neojac build <app>` builds:

- **The project's directory is sent**, packed. The platform builds from source, so that the app
  is built for the machines it runs on, and with the release of neojac that sent it
  ([below](#the-release-it-is-built-with)).
- **What a build or an install made is not sent:** `dist/`, `.jac/`, `node_modules/`, `target/`,
  `__pycache__/`, `replaced-by-neojac/`, the packages fetched into `eco/jac/`, `.git/`, and
  symbolic links. The platform installs the project's packages as `jac.toml` and `jac.lock` say,
  as `neojac install --frozen` does: a project that builds from a fresh clone builds there.
- **A package the project uses from outside its directory is refused**, since it is not sent:
  `{ path = "../shared" }` names nothing on the platform. Declare it by a version or by a
  repository ([Packages](packages.md#jac-packages)).
- **What the build says is printed as it says it,** then the app's address once it answers. A
  build that fails ends the command with status 1, and the app that was live stays live.
- **A launch waits its turn for a build.** The platform runs a few builds at once, and one of an
  account's at a time: `deploy` says it waits, and goes on when its build starts. A build has 20
  minutes.
- **A packed project is at most 256 MiB.**

An app is launched under a name, which is the first word of its address. It is the project's name
unless `--as <name>` gives another: lower-case letters, digits and hyphens, at most 40 characters.
A name belongs to the account that first launched under it, and to one app of one project:

```sh
neojac launch deploy web --as shop     # https://shop.<the platform's domain>
neojac launch deploy admin --as shop-admin
```

Launching again under the same name replaces the app with a new build of it. What it kept stays.

### The release it is built with

An app is built with the release of neojac that launched it, so the program that runs is the one
`neojac build` makes here, of a project in the same language. Which releases a platform builds apps
with is the platform's to say: its latest, and any it keeps beside it.

- **A launch from a release the platform builds apps with is built with that release.** The build
  runs `neojac version` first, so what `deploy` prints says which.
- **A neojac built from source is built with the platform's latest release.**
- **A neojac up to 0.5.3 does not say which release it is,** and is taken for 0.5.3.
- **A launch from any other release is refused** before anything is built, saying which releases
  the platform builds apps with and how to install its latest:

```text
launch: this platform builds apps with neojac 0.6.1 (its latest) and 0.6.0, and this launch was sent by neojac 0.5.4: install 0.6.1 (curl -fsSL https://github.com/jaseci-labs/neojac/releases/latest/download/install.sh | bash -s -- --version 0.6.1), check that `neojac build web` builds the project with it, and launch again
```

Install that release, as it says. A project written for another release may need changing for
it: `neojac build <app>` says where, and the launch goes through once the project builds. A launch
that waits for its build when the platform stops building apps with its release fails, saying
the same.

### What changes where an app is launched

The app is the same program. What differs is where it keeps things, since an instance of it lasts
only as long as it has callers and there may be several at once:

| What | On one machine | Launched |
|---|---|---|
| The graph ([An app's data](../apps/data.md)) | A file in the app's data directory | A database of the app's own |
| Accounts and sessions ([The server](../apps/server.md)) | A file beside it | The same database |
| Files ([Files](../apps/files.md)) | A directory beside it | Object storage, under the app's own prefix |
| Rate limits | One process's memory | Counted by every instance together |
| Scheduled functions | Run by the one process | Each run once a period, by one instance; an app asleep is woken for them, so one scheduled every few seconds never sleeps (`JAC_TICKS_OFF`, set as a secret, turns them off) |
| Jobs | A copy of the program on the same machine | A copy started for the job, which outlives the instance that asked |

The platform builds the app for a place of its own, which provides a plugin of the platform's for
each of these where this machine has the standard one
([The place a program is built for](../apps/plugins.md#the-place-a-program-is-built-for)): the
project is built as it is sent, and its `jac.toml` is read as its author wrote it.

- **What the project leaves open, the platform provides.** A program launched holds the
  platform's plugin for each abstraction its `jac.toml` names no plugin for, and runs with it.
- **An abstraction's settings hold on the platform.** `[auth] registration = false` closes
  registration there as here: they are the abstraction's, which whichever plugin runs is given
  ([An abstraction's settings](../apps/plugins.md#an-abstractions-settings)).
- **A standard plugin's own settings stay this machine's.** `[auth.accounts]` or
  `[schedule.loop_schedule]` lists that plugin, which is then built into the app beside the
  platform's; but the app starts with the platform's plugin, at that plugin's own settings, and
  what the table says of the standard plugin (`rounds`, `tick`) does not reach it.
- **A project that names a plugin itself keeps its choice** (`[store] plugin = "jsonstore"`), on
  the platform as anywhere; where it keeps its data is then that plugin's, which may be the app's
  data directory.

The app's data directory still exists, and lasts as long as one instance: nothing an app means to
keep belongs there.

## What an app is held to

An app shares the platform with others, so what one may take is bounded, and what it may reach is
its own:

| | An app has |
|---|---|
| Instances | As many as its callers need, 5 at most unless the platform is told otherwise, and never more than 10 |
| An instance | 1 CPU and 256 MiB of memory, and 1 GiB of disk at most. Its disk lasts as long as the instance |
| Jobs | Each in a copy of the app started for it, with 1 CPU and 256 MiB |
| Its database | 1 GiB, a connection for each of its instances and jobs, and 60 seconds for one statement |
| Its files | 5 GiB |
| What its instances share (limits, schedules, jobs' notes) | 16 MiB |
| Its logs | 7 days, and 64 MiB a day on each machine its instances run on: past that a line says the rest was not kept |
| Its own domains | 5 |
| The network | Requests reach it through the platform's gateway alone, which tells it each caller's address. It reaches the internet and its own database, files and shared state, and no other app |

Where the platform has them, **each instance, each job and each build runs in a virtual machine of
its own**, with a kernel of its own, on machines no part of the platform itself runs on, and has no
connection in or out until the rules above are in force for it. An app's code runs unprivileged
there, and a job it starts runs the app's own image and nothing else.

An account has at most 3 apps, and launches at most 10 times an hour. The numbers here are the
platform's defaults: whoever runs a platform sets each.

**An app over its database or its files is held:** its instances are taken away, its address
answers nothing, and `deploy` and `logs` say why (`'shop' is held: ...`). What it keeps
stays. It is held until its owner deletes it, or whoever runs the platform gives it more; launching
it again once it is under its bound brings it back. An app over what its instances share may read
and delete there, and not write, until it is under.

**Whoever runs the platform may stop an app, or an account,** and says why: the app is held the
same way, `deploy`, `logs` and the console say what they said, and a stopped account
launches nothing. It answers again once they let it go.

## Secrets

An app's secrets are variables of its environment that are never written in the project: an API's
key, an OAuth app's secret.

```sh
neojac launch secrets                         # the names that are set
neojac launch secrets set ANTHROPIC_API_KEY   # asked for, and not echoed
neojac launch secrets set MODE=fast           # given on the line
echo -n "$KEY" | neojac launch secrets set ANTHROPIC_API_KEY
neojac launch secrets unset MODE
```

A value is never printed back. An app that is running starts again with a secret that changed. The
variables the platform sets itself (the app's database, its storage) are not the owner's to set.

## Logs

`neojac launch logs` prints the last lines the app's instances and jobs said, 200 unless
`--lines <n>` says how many. Where the platform keeps logs they are kept for 7 days, whether or
not an instance runs now; a platform on one machine has only what running instances said.

## Domains

`neojac launch domains add <domain>` has another name reach the app, once its owner has shown the
domain is theirs:

```text
$ neojac launch domains add shop.example
shop.example is shop's once these records say so, where the domain's DNS is kept:
    _acme-challenge.shop.example  CNAME  k3j9x2m4p7q8r1t5v6w7.challenges.neojac.dev
    shop.example                  CNAME  shop.neojac.app
`neojac launch domains` says how far it has got
```

- **The first record is the proof,** and what the domain's certificate is issued and renewed by: it
  stays for as long as the domain is the app's. The name it points at is the account's own, so no
  one else's record proves a domain for them.
- **The second sends the domain's callers to the app.** It can wait: the certificate is made
  before any caller comes, so a site that is live elsewhere moves without a gap. A domain with no
  name before it (`example.org` itself) can't hold a `CNAME`: where its DNS is kept, use what that
  provider calls `ALIAS`, `ANAME` or CNAME flattening, to the same name.
- **`neojac launch domains` lists each domain and how far it has got:** `proving` (the record is
  not there yet, or does not name the account), `certifying` (the certificate is being issued, a
  minute or two), `live`, or `failed` with why. A domain that is not proven in 7 days is let go.
- **`remove` takes one away,** with its certificate. Both records can then go.

A domain reaches one app, and is mapped to an app that is live. The platform's own names are no
app's to map (`'...' is the platform's`). A platform on one machine maps a domain at once: there is
no one to prove it to.

## Deleting an app

`neojac launch delete` takes the app away for good: its instances, its database with its accounts
and its graph, its files, its logs, its domains, its images and its name, which anyone may then
launch under. It asks for the app's name to be typed; `--yes` says it for a script. The platform
takes it away in the minute that follows: until all it kept is gone, launching under its name is
refused (`'shop' is being deleted`).

```sh
neojac launch delete --as shop
```

## The app a command is about

`deploy` names the app it launches. `secrets`, `logs`, `domains` and `delete` are about the app the project
they are run in is launched as: the project's name, or `--as <name>`, which also lets them be run
from anywhere.

## What goes wrong

| It says | What happened |
|---|---|
| `you are not signed in` | No session is kept here, or the platform no longer takes it: `neojac launch login` |
| `this sign-in was turned away` | Whoever was at the page chose `Turn it away` |
| `not signed in: no one answered at the page in time` | No one said the program was theirs in the ten minutes the platform waits: `neojac launch login` again |
| `<address> could not be reached` | The platform did not answer |
| `the name '...' is taken by another account's app` | Launch under another name, with `--as` |
| `'...' is the project's app '...'` | That name is another app of a project: an app has a name of its own |
| `this platform builds apps with neojac ...` | The neojac that launched is a release the platform builds no app with: install the one it names ([above](#the-release-it-is-built-with)) |
| `the package '...' is at ..., outside the project` | A package declared by a path that leaves the project's directory |
| `launch <n> of <name> failed` | Its build failed, or the app did not start: what was printed above says why |
| `you have no app called '...'` | No app of that name is this account's |
| `your account's address is not checked yet` | The platform mails its accounts, and this one has not followed its link: have it mailed again at the console, and follow it |
| `the platform's operator stopped this account` | Whoever runs the platform stopped it, and says why |
| `an account has at most 3 apps` | Delete one to launch another: `neojac launch delete` |
| `an account launches at most 10 times an hour` | It says how long to wait |
| `... launches wait for a build already` | The platform's builds are full: launch again in a while |
| `'...' is held: ...` | The app is over its database or its files ([above](#what-an-app-is-held-to)) |
| `'...' is being deleted` | A deletion that was asked for is under way |
| `'...' is mapped to another app` | A domain reaches one app |
| `an app has at most 5 domains of its own` | Remove one to add another |

## Projects

A project is a git repository the platform keeps for an account, worked on in a browser at the
platform's workbench, `https://code.neojac.dev`: [`neojac code`](code.md) on a machine of its own, its
workspace, which sleeps when no one works in it and wakes when its page is opened.

```sh
neojac launch projects                 # the account's projects, and its hours this month
neojac launch projects send            # this repository, as a project
neojac launch projects clone shop      # a project, back on this machine
```

- **A project is made** empty or as a remix of another at one of its commits (both at the console,
  `https://launch.neojac.dev/console`), or sent from a machine: `projects send`, run in a git
  repository, sends every ref of it, as a project named as the repository's `jac.toml` names it
  (`--as` names it otherwise). A remix holds the other's files at that commit as one commit of its
  own, which says what it was remixed from, and none of its history.
- **Its record is its repository,** every ref of it: its branches, the checkpoints its agents'
  turns made (`refs/neojac/turns/`), and what its workspace held that was not committed, with its
  sessions of work. The platform takes what changed from the workspace as it is worked in, a
  minute apart at most, and all of it before the workspace sleeps. A workspace's disk is a cache of
  the record: one forgotten is made again from it.
- **`projects clone <name> [<directory>]`** brings the record back into a new directory (the
  project's name, by default), as a repository: its refs as they were recorded, its branch checked
  out, and the files as its workspace last held them.
- **Opening a project** at the console wakes its workspace, and opens its page at the workbench,
  where one drives it as the person who runs `neojac code` does. The page asks the workspace
  itself, at an address of the workspace's own; nothing the workspace runs answers at a name of
  the platform's. A workspace sleeps after a quarter of an hour in which no page asked it anything
  and no agent's turn ran.
- **An app is launched from a commit** of a project, at the console, as `deploy` launches one from
  a machine: the workspace gives the platform that commit's files, and the app is built from them
  with the project's release of neojac. Such an app is the project's, and stays the account's when
  the project is deleted.
- **What an account may have** is the platform's operator's to set: an account whose address is
  checked has projects (10 at most) and one workspace awake at a time, for 60 hours of each month,
  with a disk of 10 GiB; the console says what of the hours it has used. A project is worked on
  with a release of neojac whose `neojac code` is hosted, the first after 0.5.7 or later.

### The agent in a workspace

A workspace's sessions are worked with Claude, by its
[Agent Client Protocol](https://agentclientprotocol.com) adapter, which the platform runs in the
workspace. Its Agents panel lists the agents the platform gives the workspace and chooses which of
them a new session uses; the platform adds them, and the panel adds none and holds no key.

- **The platform's agent** is offered to every account whose address is checked, with an
  allowance each month of the model's use, which the platform's operator sets (about $5 to begin).
  The platform reaches the model for it: its key is never in a workspace. What each answer used is
  counted, at the prices of the model it used, and the Agents panel and the console say what of
  the month's allowance is used and what is left. Once it is used, the agent's next request is
  refused, with what to do: give a key of your own at the console. The allowance begins again with
  the month.
- **A key of your own** is given at the console, once for the account, and every workspace of the
  account then has a second agent, `claude-own`, that uses your account with the model's provider:
  what it uses is not counted against the allowance, and is your provider's to bill. The key is
  kept by the platform, given to your workspaces' agent alone, and never sent to a page: not the
  workbench's, not the console's. The console forgets it when asked to.
- **A platform whose operator gives it no key of its own for the model** offers no agent of its
  own: its workspaces have the agent of an account's own key alone, and the Agents panel says so.

## Publishing, and the gallery

A project is published from its card at the console: a **version** of it, made of one of its
commits, which then never changes, shown at a listing of the platform's gallery,
`https://neojac.dev/explore`, which anyone may open with no account. Nothing is sold; anything
listed may be played, looked inside and, unless its owner says no, remixed.

- **What a version keeps:** the commit's source, so that a remix of it does not need the project;
  what the workbench shows of the project at that commit, which **Look inside** opens read-only,
  as a recording ([code](code.md#a-recording-a-project-with-no-server)); and what there is to play
  or use.
- **What there is to play is one of the project's apps,** which the owner names. An app that runs
  no space and only serves pages (a browser space, a wasm space's canvas: a game is one) is a
  **page**: it is built for the path its version is served at (`neojac build <app> --under
  /play/<listing>/<version>/`, [building](../apps/building.md#a-page-its-host-puts-anywhere)), and
  the files that build makes of it are kept with the version and served as they are. Any
  other app runs a program, and its listing points at that app as launched from the project, which
  is launched first. A project with both is published as the one its owner names.
- **Publishing again** makes a new version at the same listing, which shows the newest; each
  version's files stay where they were.
- **Publishing asks the owner to agree to the platform's terms** of what may be published, and is
  open once the platform names them; until then the gallery says it is not open yet.
- **A listing** has a title, a line about it and tags, which its owner changes at the console,
  and says how often it was opened and remixed, counted without keeping who. Its owner withdraws
  it; the platform's operator may hold it, saying why, which its page and its owner are told.
  Anyone may report one, saying what is wrong with it.

### What a published page may do

A published page is someone else's code in its visitor's browser, so each runs apart from the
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
  keep something keeps it in the app it is published beside, or loses it when it is closed.
- **Its files are fetched from any origin** (`Access-Control-Allow-Origin: *`,
  `Cross-Origin-Resource-Policy: cross-origin`), typed as their kind, and kept for good: a version
  never changes.

### Remixing

**Remix**, at a listing's page, makes a project of the remixer's own from the version's source: one
commit, which says what it was remixed from, and none of the original's history. It is opened at
the workbench as any project is, and may be published in its turn. A project of one's own is
remixed at the console from any of its commits.

