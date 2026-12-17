impl posts -> list[PostView] {
    found = [PostView(n=p.n, author=p.author, text=p.text) for p in [root.shared --> [?:Post]]];
    return sorted(found, key=lambda (p: PostView) -> int { p.n });
}

impl save_post(author: str, text: str) -> PostView | None {
    said = text.strip();
    if said == "" or len(said) > 200 {
        return None;
    }
    with changed {
        n = len([root.shared --> [?:Post]]) + 1;
        root.shared ++> Post(n=n, author=author, text=said);
        version += 1;
        changed.notify_all();
    }
    return PostView(n=n, author=author, text=said);
}

impl add_post(text: str) -> PostView | None {
    return save_post(caller(), text);
}

impl watch_posts -> Iterator[list[PostView]] {
    seen = -1;
    while True {
        with changed {
            changed.wait_for(lambda -> bool { seen != version }, timeout=5.0);
            seen = version;
            now = posts();
        }
        yield now;
    }
}

impl reply(status: int, data: dict[str, any]) -> Response {
    return Response(status=status, body=json.dumps(data).encode());
}

impl as_json(p: PostView) -> dict[str, any] {
    return {"n": p.n, "author": p.author, "text": p.text};
}

impl healthz -> str {
    return "ok";
}

impl list_route(asked: Request) -> Response {
    return reply(200, {"posts": [as_json(p) for p in posts()]});
}

impl one_route(asked: Request, n: str) -> Response {
    for p in posts() {
        if str(p.n) == n {
            return reply(200, as_json(p));
        }
    }
    return reply(404, {"error": "no_such_post"});
}

impl add_route(asked: Request) -> Response {
    try {
        sent: any = json.loads(asked.body.decode());
    } except ValueError {
        return reply(400, {"error": "not_json"});
    }
    if not isinstance(sent, dict) or not isinstance(sent.get("text"), str) {
        return reply(400, {"error": "text_missing"});
    }
    made = save_post(caller(), sent["text"]);
    if made is None {
        return reply(422, {"error": "text_length"});
    }
    return reply(201, as_json(made));
}
