# web_app

A small app with a server and a page, to start one from. Its subject is a board of posts: whoever
signs in adds to it, every open page shows a new post as it is made, and the same board is served
as plain HTTP routes. `AGENTS.md` is the page to read before changing it: which file holds each
pattern, the commands, and what a Python or JavaScript habit gets wrong here.

## Run it

```sh
neojac run web_app                    # builds what changed, serves 127.0.0.1:8000, keeps data in .jac/data/web_app
HOST=0.0.0.0 PORT=8080 ./start.sh     # builds and serves, its data in ./data (DATA= moves it, RELEASE=1 optimizes)
neojac test
```

`POST /__jac/auth/register` with a `username` and a `password` gives a `token`. Sent as
`Authorization: Bearer <token>`, it signs a call in:

| Request | Answer |
|---|---|
| `POST /api/posts` with `{"text": "first"}`, signed in | 201 `{"n": 1, "author": "amy", "text": "first"}` |
| The same, signed in as no one | 401 `{"ok": false, "kind": "rejected", "detail": "This needs a signed-in caller."}` |
| `GET /api/posts/1` | 200 and the post |
| `GET /api/posts/9` | 404 `{"error": "no_such_post"}` |
| `GET /healthz` | `ok` |

## Starting an app from it

Copy the directory, then give the app its name in `jac.toml` (`name`), in `archwire.jac` (`app`)
and in `start.sh` (`APP`). `neojac run <name>` and `JAC_<NAME>_LISTEN` follow it.

- **A stream holds one of the server's 256 calls** for as long as its page is open
  ([#237](https://github.com/jaseci-labs/neojac/issues/237)).
- **While no one is signed in, the browser's console shows a 401:** the runtime asking who is.
