graph layers {
    svc | web | pages.index;
}

graph spaces {
    space api: native { svc; }
    space site: browser { entry web; pages.*; }

    app web_app { run api; serve site; }
}

graph import {
    svc ++> pages.index { PostView, add_post, watch_posts }
}
