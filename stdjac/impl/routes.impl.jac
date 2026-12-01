impl restspec(
    f: Callable,
    method: HTTPMethod,
    path: str,
    produces: str | None = None,
    envelope: bool | None = None,
    headers: dict[str, str] | None = None,
) {
    comptime assert len(path) > 0 and path[0] == "/", "@restspec's path starts with '/'";
    shape = route_shape(path);
    takes = 0;
    for p in params(f) {
        if p.type == Request {
            takes = takes + 1;
        } else {
            comptime assert p.type == str
                and (
                    ("{" + p.name + "}") in path or ("{" + p.name + "...}") in path
                ), "a function served at a path of its own takes the request, as a Request, and "
                "each part of its path that varies, as a str of that part's name";
        }
    }
    comptime assert takes <= 1, "a function served at a path of its own takes the request once";
    comptime assert len(params(f)) - takes
        == route_parts(
            path
        ), "a function served at a path of its own takes each part of its path that varies, as a "
        "str of that part's name";
    markup = returns(f) == Markup;
    replies = returns(f) == Response;
    note(
        f,
        "restspec",
        (
            method,
            path,
            produces
                if produces is not None
                else ("text/html; charset=utf-8" if markup else "text/plain"),
            envelope if envelope is not None else not markup and not replies,
            headers,
            markup,
            shape,
            takes == 1 or replies or shape != path,
            replies,
        ),
    );
}

impl route_shape(path: str) -> str {
    shape = "";
    segs = path.split("/");
    i = 0;
    for seg in segs {
        if i > 0 {
            if seg.startswith("{") and seg.endswith("...}") {
                comptime assert i
                    == len(segs)
                        - 1, "a part of @restspec's path that takes the rest of it is its last";
                shape = shape + "/**";
            } elif seg.startswith("{") and seg.endswith("}") {
                shape = shape + "/*";
            } else {
                comptime assert not "{" in seg
                    and not "}"
                        in seg, "a part of @restspec's path that varies is a whole part, {name} or "
                    "{name...}";
                shape = shape + "/" + seg;
            }
        }
        i = i + 1;
    }
    return shape;
}

impl route_parts(path: str) -> int {
    found = 0;
    for seg in path.split("/") {
        if seg.startswith("{") {
            found = found + 1;
        }
    }
    return found;
}

impl shapes_meet(a: str, b: str) -> bool {
    x = a.split("/");
    y = b.split("/");
    i = 0;
    while i < len(x) and i < len(y) {
        if x[i] == "**" or y[i] == "**" {
            return True;
        }
        if x[i] != y[i] and x[i] != "*" and y[i] != "*" {
            return False;
        }
        i = i + 1;
    }
    return len(x) == len(y);
}

impl routes -> list[RestRoute] {
    if len(_routes_read) == 0 {
        _routes_read.append(True);
        comptime for n in noted("restspec") {
            comptime for m in noted("restspec") {
                comptime assert n.module + "." + n.name == m.module + "." + m.name
                    or n.value[1] == m.value[1] and n.value[0] != m.value[0]
                    or n.value[1] != m.value[1]
                        and (
                            n.value[6] == n.value[1]
                            or m.value[6] == m.value[1]
                            or not shapes_meet(n.value[6], m.value[6])
                        ), "@restspec at "
                    + n.value[1]
                    + " ("
                    + n.module
                    + "."
                    + n.name
                    + ") and at "
                    + m.value[1]
                    + " ("
                    + m.module
                    + "."
                    + m.name
                    + ") could answer one request: of two paths that vary, one has a fixed part "
                        "where the other's varies";
            }
            sent_with: dict[str, str] | None = n.value[4];
            _routes.append(
                RestRoute(
                    method=n.value[0],
                    path=n.value[1],
                    shape=n.value[6],
                    produces=n.value[2],
                    envelope=n.value[3],
                    headers=sent_with,
                    markup=n.value[5],
                    whole=n.value[7],
                    replies=n.value[8],
                    module=n.module,
                    name=n.name,
                    run=lambda (parts: dict[str, str], asked: Request) -> any {
                        a = restore(args_type(n.decl));
                        comptime for p in params(n.decl) {
                            comptime if p.type == Request {
                                set_field(a, p.name, asked);
                            } else {
                                set_field(a, p.name, parts[p.name]);
                            }
                        }
                        return apply(n.decl, a);
                    },
                ),
            );
        }
    }
    return _routes;
}

impl route_of(method: str, path: str) -> tuple[RestRoute, dict[str, str]] | None {
    held = routes();
    for r in held {
        if r.shape == r.path and r.path == path and r.method.value == method {
            return (r, {});
        }
    }
    for r in held {
        if r.shape == r.path or r.method.value != method {
            continue;
        }
        parts = parts_of(r.shape, path, r.path);
        if parts is not None {
            return (r, parts);
        }
    }
    return None;
}

impl parts_of(shape: str, path: str, route: str) -> dict[str, str] | None {
    names = route.split("/");
    given = path.split("/");
    out: dict[str, str] = {};
    for (i, seg) in enumerate(names) {
        if seg.startswith("{") and seg.endswith("...}") {
            if len(given) <= i {
                return None;
            }
            out[seg[1:-4]] = urllib.parse.unquote("/".join(given[i:]));
            return out;
        }
        if i >= len(given) {
            return None;
        }
        if seg.startswith("{") {
            if given[i] == "" {
                return None;
            }
            out[seg[1:-1]] = urllib.parse.unquote(given[i]);
        } elif seg != given[i] {
            return None;
        }
    }
    return out if len(names) == len(given) else None;
}

impl route_answer(
    r: RestRoute, parts: dict[str, str], asked: Request, caller: str, trusted: bool
) -> Response {
    e = endpoint_named(r.module, r.name);
    if r.whole {
        if e is None and not trusted {
            failed = reply_fail(403, "rejected", "an internal endpoint");
            return Response(status=failed[0], body=failed[1]);
        }
        if e is not None {
            no = refused(r.module, r.name, caller, trusted);
            if no is not None {
                return Response(status=no[0], body=no[1]);
            }
        }
        out: any = None;
        try {
            out = kept_call(caller, lambda -> any { return r.run(parts, asked); });
        } except Exception as x {
            print(f"route {r.path} failed: {type(x).__name__}: {x}{raised_at(x)}");
            failed = reply_fail(500, "failed", r.path + " failed");
            return Response(status=failed[0], body=failed[1]);
        }
        if r.replies {
            made: Response = out;
            told = made.events;
            if told is not None {
                made.events = kept_events(r.path, caller, told);
            }
            return made;
        }
        return body_of(r, out);
    }
    status = 200;
    reply = b"";
    if e is not None {
        (status, reply) = answer(e.path(), b"", caller, trusted);
    } elif not trusted {
        (status, reply) = reply_fail(403, "rejected", "an internal endpoint");
    } else {
        try {
            out: any = kept_call(caller, lambda -> any { return r.run(parts, asked); });
            if r.markup {
                drawn: Markup = out;
                out = encode(drawn);
            }
            reply = json.dumps({"ok": True, "data": json_values(out)}).encode("utf-8");
        } except Exception as x {
            print(f"route {r.path} failed: {type(x).__name__}: {x}{raised_at(x)}");
            (status, reply) = reply_fail(500, "failed", r.path + " failed");
        }
    }
    if r.envelope or status != 200 {
        return Response(status=status, ctype="application/json", body=reply);
    }
    data: any = json.loads(reply.decode("utf-8"))["data"];
    if r.markup {
        data = decode[Markup](data).text;
    }
    if not isinstance(data, str) {
        print(
            f"route {r.path} failed: its function gives a {type(data).__name__}, not the str its "
            f"body is",
        );
        (status, reply) = reply_fail(500, "failed", r.path + " failed");
        return Response(status=status, ctype="application/json", body=reply);
    }
    text: str = data;
    return Response(
        status=200, ctype=r.produces, body=text.encode("utf-8"), headers=r.headers or {}
    );
}

impl body_of(r: RestRoute, out: any) -> Response {
    given: any = out;
    if r.markup {
        made: Markup = out;
        given = made.text;
    }
    if r.envelope {
        return Response(
            status=200,
            ctype="application/json",
            body=json.dumps({"ok": True, "data": json_values(given)}).encode("utf-8"),
        );
    }
    if not isinstance(given, str) {
        print(
            f"route {r.path} failed: its function gives a {type(given).__name__}, not the str its "
            f"body is",
        );
        failed = reply_fail(500, "failed", r.path + " failed");
        return Response(status=failed[0], ctype="application/json", body=failed[1]);
    }
    text: str = given;
    return Response(
        status=200, ctype=r.produces, body=text.encode("utf-8"), headers=r.headers or {}
    );
}

impl kept_events(path: str, caller: str, events: Iterator[bytes]) -> Iterator[bytes] {
    f = Flight();
    try {
        f = stream_begun(caller);
    } except StoreConflict as lost {
        print(f"route {path} gave way to other calls: {lost}");
        events.close();
        return;
    }
    stream_paused(f);
    ended = False;
    try {
        forever {
            got: list[bytes] = [];
            undone = stream_resumed(f);
            try {
                if undone is not None {
                    events.close();
                } else {
                    for piece in events {
                        got.append(piece);
                        break;
                    }
                    if len(got) == 0 {
                        stream_kept(f);
                    }
                }
            } finally {
                stream_paused(f);
            }
            if undone is not None {
                raise undone;
            }
            if len(got) == 0 {
                break;
            }
            yield got[0];
        }
        ended = True;
    } except GeneratorExit {
        if not ended {
            left = stream_resumed(f);
            try {
                events.close();
                if left is None {
                    stream_kept(f);
                }
            } except StoreConflict as refused {
                left = refused;
            } finally {
                stream_paused(f);
            }
            if left is not None {
                print(f"route {path} kept nothing of what it made: {left}");
            }
        }
        raise;
    } except StoreConflict as lost {
        print(f"route {path} kept nothing of what it made: {lost}");
    } except Exception as x {
        print(f"route {path} failed: {type(x).__name__}: {x}{raised_at(x)}");
    }
}
