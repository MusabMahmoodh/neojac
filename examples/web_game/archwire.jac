graph layers {
    svc | play | pages.index;
}

graph spaces {
    space api: native { svc; }
    space site: browser { play | pages.*; }

    app web_game { run api; serve site; }
}

graph import {
    svc ++> pages.index { Row, board, submit }
    play ++> pages.index { World, fresh }
}
