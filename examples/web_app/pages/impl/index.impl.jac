impl page -> JsxPage {
    has user: str = "";
    has count: int = 0;
    has cv: Ref[any] = Ref(None);
    has raf: Ref[any] = Ref(None);

    async def refresh {
        user = await signed_in_as();
        if user != "" {
            count = await my_count();
        }
    }

    async def enter {
        if await sign_in() {
            await refresh();
        }
    }

    async def leave {
        await sign_out();
        user = "";
    }

    async def add {
        try {
            count = await bump();
        } except RemoteRejected {
            user = "";
        }
    }

    async can with entry {
        ctx: any = cv.current.getContext("2d");
        x: list[float] = [0.0];
        def frame(ts: float) {
            x[0] = (x[0] + 2.0) % float(WIDTH - SIZE);
            ctx.clearRect(0, 0, WIDTH, HEIGHT);
            ctx.fillRect(x[0], (HEIGHT - SIZE) / 2, SIZE, SIZE);
            raf.current = requestAnimationFrame(frame);
        }
        raf.current = requestAnimationFrame(frame);
        await refresh();
    }

    can with exit {
        cancelAnimationFrame(raf.current);
    }

    return <main>
        <canvas ref={cv} width={WIDTH} height={HEIGHT}></canvas>
        {<p>
            {user}
            <button onClick={add}>{count}</button>
            <button onClick={leave}>sign out</button>
        </p>
            if user != ""
            else <button onClick={enter}>sign in</button>}
    </main>;
}
