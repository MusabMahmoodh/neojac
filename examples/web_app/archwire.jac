graph layers {
    layer service { svc; }
    layer pages { pages.*; }
}

graph spaces {
    space api: native { svc; }
    space site: browser { pages.*; }

    app web_app { run api; serve site; }
}

graph import {
    edge Calls: service --> pages;

    svc ++> pages.index { bump, my_count }
}
