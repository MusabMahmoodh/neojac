graph layers {
    layer service { svc; }
    layer rules { play; }
    layer pages { pages.*; }
}

graph spaces {
    space api: native { svc; }
    space site: browser { play | pages.*; }

    app web_game { run api; serve site; }
}

graph import {
    edge Calls: service --> pages;
    edge Uses: rules --> pages;

    svc ++> pages.index { Row, board, submit }
    play ++> pages.index { World, fresh }
}
