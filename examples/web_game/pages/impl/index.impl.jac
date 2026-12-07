impl page -> JsxPage {
    has user: str = "";
    has last: int = -1;
    has rows: list[Row] = [];
    has cv: Ref[any] = Ref(None);
    has raf: Ref[any] = Ref(None);
    has stop: Ref[any] = Ref(None);
    has world: Ref[any] = Ref(None);

    async def refresh {
        user = await signed_in_as();
        rows = await board();
    }

    async def enter {
        if await sign_in() {
            await refresh();
            if last >= 0 {
                await finish(last);
            }
        }
    }

    async def leave {
        await sign_out();
        user = "";
    }

    def restart {
        world.current = fresh(seed_from_url());
        last = -1;
    }

    async def finish(score: int) {
        last = score;
        if user == "" {
            return;
        }
        try {
            await submit(user, score);
            rows = await board();
        } except RemoteRejected {
            user = "";
        }
    }

    async can with entry {
        ctx: any = cv.current.getContext("2d");
        world.current = fresh(seed_from_url());
        held: dict[str, bool] = {"ArrowLeft": False, "ArrowRight": False};
        then: list[float] = [-1.0];
        audio: list[any] = [];
        def key(e: any, down: bool) {
            if e.key in held {
                e.preventDefault();
                held[e.key] = down;
            }
        }
        def frame(ts: float) {
            dt = 0.0 if then[0] < 0.0 else min((ts - then[0]) / 1000.0, 0.05);
            then[0] = ts;
            w: World = world.current;
            if not w.over {
                w.advance(held["ArrowLeft"], held["ArrowRight"], dt);
                if w.over {
                    beep(audio, 220.0);
                    js_promise(finish(w.score));
                }
            }
            draw(ctx, w);
            raf.current = requestAnimationFrame(frame);
        }
        state = lambda -> dict[str, any] {
            return {
                "score": world.current.score,
                "over": world.current.over,
                "x": world.current.x,
                "blocks": [b.x for b in world.current.blocks],
            };
        };
        api: list[tuple[str, any]] = [("start", restart), ("state", state)];
        js_set_item(window, "game", Object.fromEntries(api));
        stop.current = new(AbortController);
        window.addEventListener(
            "keydown", lambda (e: any) { key(e, True); }, {"signal": stop.current.signal}
        );
        window.addEventListener(
            "keyup", lambda (e: any) { key(e, False); }, {"signal": stop.current.signal}
        );
        raf.current = requestAnimationFrame(frame);
        await refresh();
    }

    can with exit {
        cancelAnimationFrame(raf.current);
        stop.current.abort();
    }

    return <main>
        <canvas ref={cv} width={300} height={400}></canvas>
        {<p>{"Game over: " + str(last)}<button onClick={restart}>play again</button></p>
            if last >= 0
            else <p>Arrow keys move.</p>}
        {<p>{user}<button onClick={leave}>sign out</button></p>
            if user != ""
            else <button onClick={enter}>sign in to keep your score</button>}
        <ol>{[<li key={i}>{r.name + " " + str(r.score)}</li> for (i, r) in enumerate(rows)]}</ol>
    </main>;
}

impl seed_from_url -> int {
    s: any = new(URLSearchParams, window.location.search).get("seed");
    if s is None or s is JsNull or not new(RegExp, "^[0-9]{1,9}$").test(s) {
        return Math.floor(Math.random() * 1000000.0);
    }
    return parseInt(s);
}

impl draw(ctx: any, w: World) {
    ctx.fillStyle = "#111";
    ctx.fillRect(0, 0, w.width, w.height);
    ctx.fillStyle = "#4c8";
    ctx.fillRect(w.x, w.height - w.size, w.size, w.size);
    ctx.fillStyle = "#e54";
    for b in w.blocks {
        ctx.fillRect(b.x, b.y, w.size, w.size);
    }
}

impl beep(audio: list[any], hz: float) {
    if not audio {
        audio.append(new(AudioContext));
    }
    ac: any = audio[0];
    osc: any = ac.createOscillator();
    vol: any = ac.createGain();
    osc.frequency.value = hz;
    vol.gain.value = 0.05;
    osc.connect(vol);
    vol.connect(ac.destination);
    osc.start();
    osc.stop(ac.currentTime + 0.15);
}
