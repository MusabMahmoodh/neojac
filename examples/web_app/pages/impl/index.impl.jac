impl page -> JsxPage {
    has user: str = "";
    has draft: str = "";
    has error: str = "";
    has posts: list[PostView] = [];

    async can with entry {
        user = await signed_in_as();
    }

    async can with entry {
        try {
            async for now in watch_posts() {
                posts = now;
            }
        } except RemoteError {
            error = "The live updates stopped. Reload the page.";
        }
    }

    async def enter {
        if await sign_in() {
            user = await signed_in_as();
        }
    }

    async def leave {
        await sign_out();
        user = "";
        error = "";
    }

    async def send(e: any) {
        e.preventDefault();
        error = "";
        try {
            made = await add_post(draft);
            if made is None {
                error = "Write 1 to 200 characters.";
            } else {
                draft = "";
            }
        } except RemoteError as err {
            error = err.detail;
        }
    }

    return <section>
        <h1>Web app</h1>
        {<div>
            <p>Signed in as <b data-testid="user">{user}</b> <button
                    onClick={leave}
                >Sign out</button></p>
            <form onSubmit={send}>
                <input
                    name="text"
                    aria-label="Text"
                    value={draft}
                    onInput={lambda (e: any) { draft = e.target.value; }}
                />
                <button type="submit">Post</button>
            </form>
        </div>
            if user != ""
            else <button onClick={enter}>Sign in</button>}
        {<p class="error" role="alert">{error}</p> if error != "" else None}
        <ul data-testid="posts">
            {[<li key={p.n}><b>{p.author}</b> {p.text}</li> for p in posts]}
        </ul>
    </section>;
}
